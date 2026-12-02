package com.thang.chargeops.station.mcp;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class OwnerAiAgentCatalogTest {

    private final OwnerAiAgentCatalog.Response catalog = OwnerAiAgentCatalog.build();

    @Test
    void listsEveryRegisteredToolAsReadOnly() {
        assertEquals(List.of("get_owner_activity", "get_owner_daily_station_report", "get_owner_operations_summary",
                        "get_owner_station_detail", "list_owner_equipment_attention", "list_owner_stations",
                        "list_owner_support_tickets"),
                catalog.tools().stream().map(OwnerAiAgentCatalog.Tool::name).toList());
        assertTrue(catalog.tools().stream().allMatch(OwnerAiAgentCatalog.Tool::readOnly));
    }

    @Test
    void exposesArgumentNamesAndRequirements() {
        OwnerAiAgentCatalog.Tool detail = catalog.tools().stream()
                .filter(tool -> tool.name().equals("get_owner_station_detail")).findFirst().orElseThrow();

        assertEquals(List.of(new OwnerAiAgentCatalog.Argument("stationCode", true),
                new OwnerAiAgentCatalog.Argument("period", false)), detail.arguments());
    }

    @Test
    void listsPromptsWithTheirArguments() {
        assertEquals(List.of("daily_operations_briefing", "station_maintenance_review"),
                catalog.prompts().stream().map(OwnerAiAgentCatalog.Prompt::name).toList());
        OwnerAiAgentCatalog.Prompt review = catalog.prompts().get(1);
        assertEquals(List.of(new OwnerAiAgentCatalog.Argument("stationCode", true)), review.arguments());
    }
}
