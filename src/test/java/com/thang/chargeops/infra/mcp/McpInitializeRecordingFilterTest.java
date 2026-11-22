package com.thang.chargeops.infra.mcp;

import com.thang.chargeops.infra.persistence.CurrentActorContext;
import jakarta.servlet.FilterChain;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import tools.jackson.databind.json.JsonMapper;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

class McpInitializeRecordingFilterTest {

    private static final String INITIALIZE =
            "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2025-06-18\"}}";
    private static final String OK_RESULT = "{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"protocolVersion\":\"2025-06-18\"}}";

    private final OwnerMcpConnectionStore store = mock(OwnerMcpConnectionStore.class);
    private final CurrentActorContext actor = new CurrentActorContext();
    private final UUID ownerId = UUID.randomUUID();
    private final McpInitializeRecordingFilter filter =
            new McpInitializeRecordingFilter(store, actor, JsonMapper.builder().build());

    @BeforeEach
    void authenticate() {
        Jwt jwt = Jwt.withTokenValue("token").header("alg", "none").subject("owner-subject")
                .issuedAt(Instant.now()).expiresAt(Instant.now().plusSeconds(60)).build();
        SecurityContextHolder.getContext().setAuthentication(
                new JwtAuthenticationToken(jwt, List.of(new SimpleGrantedAuthority("ROLE_OWNER"))));
        actor.set(ownerId);
    }

    @AfterEach
    void clear() {
        SecurityContextHolder.clearContext();
        actor.clear();
    }

    @Test
    void recordsSuccessfulInitializeAndStillDeliversBodyAndResponse() throws Exception {
        AtomicReference<String> seenBody = new AtomicReference<>();
        MockHttpServletResponse response = run(post(INITIALIZE), 200, OK_RESULT, seenBody);

        verify(store).recordInitialize(ownerId);
        assertEquals(INITIALIZE, seenBody.get());
        assertEquals(OK_RESULT, response.getContentAsString());
    }

    @Test
    void recordsInitializeAnsweredAsServerSentEvent() throws Exception {
        run(post(INITIALIZE), 200, "event: message\ndata: " + OK_RESULT + "\n\n", new AtomicReference<>());

        verify(store).recordInitialize(ownerId);
    }

    @Test
    void ignoresOtherMethods() throws Exception {
        run(post("{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{}}"), 200, OK_RESULT,
                new AtomicReference<>());

        verify(store, never()).recordInitialize(any());
    }

    @Test
    void ignoresInitializeThatReturnedAnErrorOrFailedStatus() throws Exception {
        run(post(INITIALIZE), 200, "{\"jsonrpc\":\"2.0\",\"id\":1,\"error\":{\"code\":-32602,\"message\":\"bad\"}}",
                new AtomicReference<>());
        run(post(INITIALIZE), 500, OK_RESULT, new AtomicReference<>());

        verify(store, never()).recordInitialize(any());
    }

    @Test
    void ignoresRequestsWithoutAuthenticationOrActor() throws Exception {
        actor.clear();
        run(post(INITIALIZE), 200, OK_RESULT, new AtomicReference<>());
        SecurityContextHolder.clearContext();
        run(post(INITIALIZE), 200, OK_RESULT, new AtomicReference<>());

        verify(store, never()).recordInitialize(any());
    }

    @Test
    void storeFailureNeverChangesTheMcpResponse() throws Exception {
        doThrow(new IllegalStateException("db down")).when(store).recordInitialize(any());

        MockHttpServletResponse response = run(post(INITIALIZE), 200, OK_RESULT, new AtomicReference<>());

        assertEquals(200, response.getStatus());
        assertEquals(OK_RESULT, response.getContentAsString());
    }

    @Test
    void oversizedBodiesAreForwardedIntactWithoutInspection() throws Exception {
        String padding = "x".repeat(McpInitializeRecordingFilter.MAX_INSPECTED_BYTES + 100);
        String big = "{\"jsonrpc\":\"2.0\",\"method\":\"initialize\",\"params\":{\"pad\":\"" + padding + "\"}}";
        AtomicReference<String> seenBody = new AtomicReference<>();

        run(post(big), 200, OK_RESULT, seenBody);

        assertEquals(big, seenBody.get());
        verify(store, never()).recordInitialize(any());
    }

    private static MockHttpServletRequest post(String body) {
        MockHttpServletRequest request = new MockHttpServletRequest("POST", "/mcp");
        request.setContentType("application/json");
        request.setContent(body.getBytes(StandardCharsets.UTF_8));
        return request;
    }

    private MockHttpServletResponse run(MockHttpServletRequest request, int status, String body,
                                        AtomicReference<String> seenBody) throws Exception {
        MockHttpServletResponse response = new MockHttpServletResponse();
        FilterChain chain = (req, res) -> {
            seenBody.set(new String(req.getInputStream().readAllBytes(), StandardCharsets.UTF_8));
            ((jakarta.servlet.http.HttpServletResponse) res).setStatus(status);
            res.getOutputStream().write(body.getBytes(StandardCharsets.UTF_8));
        };
        filter.doFilter(request, response, chain);
        return response;
    }
}
