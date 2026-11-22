package com.thang.chargeops.infra.mcp;

import com.thang.chargeops.infra.persistence.CurrentActorContext;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ReadListener;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletInputStream;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletRequestWrapper;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpMethod;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingResponseWrapper;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.SequenceInputStream;
import java.nio.charset.StandardCharsets;
import java.util.Optional;
import java.util.UUID;

/**
 * Records that an authenticated owner completed an MCP {@code initialize}. Runs after authentication,
 * the owner check and rate limiting. It only inspects the request in memory to read the JSON-RPC method
 * and the response to confirm a {@code result}; nothing from either is stored or logged, and a recording
 * failure never changes the MCP response.
 */
public class McpInitializeRecordingFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(McpInitializeRecordingFilter.class);
    static final int MAX_INSPECTED_BYTES = 16 * 1024;

    private final OwnerMcpConnectionStore store;
    private final CurrentActorContext currentActorContext;
    private final ObjectMapper objectMapper;

    public McpInitializeRecordingFilter(OwnerMcpConnectionStore store, CurrentActorContext currentActorContext,
                                        ObjectMapper objectMapper) {
        this.store = store;
        this.currentActorContext = currentActorContext;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        if (!HttpMethod.POST.matches(request.getMethod())
                || !(SecurityContextHolder.getContext().getAuthentication()
                instanceof JwtAuthenticationToken authentication) || !authentication.isAuthenticated()) {
            filterChain.doFilter(request, response);
            return;
        }

        byte[] head = request.getInputStream().readNBytes(MAX_INSPECTED_BYTES + 1);
        boolean withinLimit = head.length <= MAX_INSPECTED_BYTES;
        HttpServletRequest replayable = new ReplayedRequest(request, head, withinLimit);
        if (!withinLimit || !isInitialize(head)) {
            filterChain.doFilter(replayable, response);
            return;
        }

        ContentCachingResponseWrapper cached = new ContentCachingResponseWrapper(response);
        try {
            filterChain.doFilter(replayable, cached);
            if (cached.getStatus() == HttpServletResponse.SC_OK && hasResult(cached.getContentAsByteArray())) {
                record();
            }
        } finally {
            cached.copyBodyToResponse();
        }
    }

    private boolean isInitialize(byte[] body) {
        try {
            JsonNode node = objectMapper.readTree(new String(body, StandardCharsets.UTF_8));
            return node != null && node.isObject() && "initialize".equals(node.path("method").asString(""));
        } catch (RuntimeException notJson) {
            return false;
        }
    }

    /** Accepts a plain JSON body or the JSON carried by a single SSE {@code data:} line. */
    private boolean hasResult(byte[] body) {
        String text = new String(body, StandardCharsets.UTF_8).trim();
        if (!text.startsWith("{")) {
            Optional<String> data = text.lines().map(String::strip)
                    .filter(line -> line.startsWith("data:")).map(line -> line.substring(5).strip())
                    .filter(line -> line.startsWith("{")).findFirst();
            if (data.isEmpty()) return false;
            text = data.get();
        }
        try {
            JsonNode node = objectMapper.readTree(text);
            return node != null && node.isObject() && node.has("result") && !node.has("error");
        } catch (RuntimeException notJson) {
            return false;
        }
    }

    private void record() {
        try {
            Optional<UUID> owner = currentActorContext.get();
            if (owner != null && owner.isPresent()) store.recordInitialize(owner.get());
        } catch (RuntimeException failure) {
            log.warn("Could not record MCP connection time ({})", failure.getClass().getSimpleName());
        }
    }

    /** Replays the bytes already read, followed by whatever is left of the original stream. */
    private static final class ReplayedRequest extends HttpServletRequestWrapper {
        private final byte[] head;
        private final boolean fullyRead;
        private ServletInputStream stream;

        ReplayedRequest(HttpServletRequest request, byte[] head, boolean fullyRead) {
            super(request);
            this.head = head;
            this.fullyRead = fullyRead;
        }

        @Override
        public ServletInputStream getInputStream() throws IOException {
            if (stream == null) {
                InputStream source = fullyRead
                        ? new ByteArrayInputStream(head)
                        : new SequenceInputStream(new ByteArrayInputStream(head), super.getInputStream());
                stream = new ServletInputStream() {
                    @Override public int read() throws IOException { return source.read(); }
                    @Override public int read(byte[] b, int off, int len) throws IOException { return source.read(b, off, len); }
                    @Override public boolean isFinished() { try { return source.available() == 0 && fullyRead; } catch (IOException e) { return true; } }
                    @Override public boolean isReady() { return true; }
                    @Override public void setReadListener(ReadListener listener) { throw new UnsupportedOperationException(); }
                };
            }
            return stream;
        }

        @Override
        public java.io.BufferedReader getReader() throws IOException {
            String encoding = getCharacterEncoding();
            java.nio.charset.Charset charset = encoding == null ? StandardCharsets.UTF_8
                    : java.nio.charset.Charset.forName(encoding);
            return new java.io.BufferedReader(new java.io.InputStreamReader(getInputStream(), charset));
        }
    }
}
