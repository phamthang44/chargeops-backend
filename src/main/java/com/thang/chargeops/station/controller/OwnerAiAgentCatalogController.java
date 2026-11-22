package com.thang.chargeops.station.controller;

import com.thang.chargeops.common.constant.SystemConstant;
import com.thang.chargeops.common.response.ApiResult;
import com.thang.chargeops.infra.mcp.OwnerMcpConnectionStore;
import com.thang.chargeops.profile.support.CurrentProfileProvider;
import com.thang.chargeops.station.mcp.OwnerAiAgentCatalog;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;

@RestController
@RequestMapping(SystemConstant.API_URL_PATTERN + "owner/ai-agents")
@PreAuthorize("hasRole('OWNER')")
@RequiredArgsConstructor
public class OwnerAiAgentCatalogController {

    private final OwnerMcpConnectionStore connectionStore;
    private final CurrentProfileProvider profiles;

    /** Tools and prompts the MCP server registers for owners. Static metadata only, no owner data. */
    @GetMapping("/catalog")
    public ResponseEntity<ApiResult<OwnerAiAgentCatalog.Response>> catalog() {
        return noStore(OwnerAiAgentCatalog.build());
    }

    /**
     * When the signed-in owner last completed a successful MCP initialize, or null if never.
     * MCP is stateless: this is evidence of a past connection, not a live session.
     */
    @GetMapping("/connection")
    public ResponseEntity<ApiResult<ConnectionStatus>> connection() {
        Instant last = connectionStore.lastInitializedAt(profiles.requireProfileId()).orElse(null);
        return noStore(new ConnectionStatus(last));
    }

    public record ConnectionStatus(Instant lastInitializedAt) {}

    private static <T> ResponseEntity<ApiResult<T>> noStore(T data) {
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(ApiResult.success(data));
    }
}
