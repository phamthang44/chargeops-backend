package com.thang.chargeops.station.mcp;

import com.thang.chargeops.station.dto.dashboard.OwnerDashboardActivityResponse;
import com.thang.chargeops.station.dto.dashboard.OwnerDashboardAttentionPageResponse;
import com.thang.chargeops.station.dto.dashboard.OwnerDashboardStationPageResponse;
import com.thang.chargeops.station.dto.station.response.OwnerOperationsSummaryResponse;
import com.thang.chargeops.station.service.OwnerDashboardService;
import org.junit.jupiter.api.Test;
import org.springframework.ai.mcp.annotation.McpTool;

import java.lang.reflect.Method;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.Arrays;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class OwnerOperationsMcpToolsTest {

    private final OwnerDashboardService dashboard = mock(OwnerDashboardService.class);
    private final OwnerMcpDailyData dailyData = mock(OwnerMcpDailyData.class);
    private final OwnerOperationsMcpTools tools = new OwnerOperationsMcpTools(dashboard, dailyData);

    @Test
    void summaryReturnsAggregatesWithoutInternalIdentifiers() throws Exception {
        when(dashboard.summary()).thenReturn(new OwnerOperationsSummaryResponse(
                Instant.parse("2026-11-17T10:00:00Z"), LocalDate.of(2026, 11, 17), "Asia/Ho_Chi_Minh",
                new OwnerOperationsSummaryResponse.Stations(3, 2, 2, 1, 5, 6),
                new OwnerOperationsSummaryResponse.Hardware(12, 6, 2, 1, 3, 4, BigDecimal.valueOf(17.5))));

        OwnerOperationsMcpTools.OperationsSummary result = tools.getOwnerOperationsSummary();

        assertEquals(3, result.totalStations());
        assertEquals(12, result.totalConnectors());
        assertEquals(BigDecimal.valueOf(17.5), result.averageUtilizationPercent());
        assertFalse(recordHasField(OwnerOperationsMcpTools.OperationsSummary.class, "ownerId"));
    }

    @Test
    void stationAndEquipmentToolsApplyFixedOwnerScopedBoundsAndRemoveIds() throws Exception {
        UUID stationId = UUID.randomUUID();
        UUID entityId = UUID.randomUUID();
        Instant now = Instant.parse("2026-11-17T10:00:00Z");
        when(dashboard.stations(null, "7d", 1, 20)).thenReturn(new OwnerDashboardStationPageResponse(
                now, "7d", now.minusSeconds(604800), now, List.of(new OwnerDashboardStationPageResponse.Station(
                stationId, "ST-01", "Station 01", "ACTIVE", 4, 2, 1, 1, 3)), 1, 20, 1));
        when(dashboard.attention(null, "EQUIPMENT", 1, 20)).thenReturn(new OwnerDashboardAttentionPageResponse(
                now, "EQUIPMENT", List.of(new OwnerDashboardAttentionPageResponse.Item("EQUIPMENT", entityId,
                "CP-01", stationId, "Station 01", "CONNECTOR_OFFLINE", "OPEN", now)), 1, 20, 1));

        OwnerOperationsMcpTools.StationList stations = tools.listOwnerStations(null, null);
        OwnerOperationsMcpTools.EquipmentAttentionList attention = tools.listOwnerEquipmentAttention(null, null);

        assertEquals("ST-01", stations.items().getFirst().stationCode());
        assertFalse(stations.hasMore());
        assertEquals(0, stations.nextPage());
        assertFalse(recordHasField(OwnerOperationsMcpTools.Station.class, "stationId"));
        assertEquals("CONNECTOR_OFFLINE", attention.items().getFirst().reasonCode());
        assertFalse(recordHasField(OwnerOperationsMcpTools.EquipmentAttention.class, "entityId"));
        verify(dashboard).stations(null, "7d", 1, 20);
        verify(dashboard).attention(null, "EQUIPMENT", 1, 20);
    }

    @Test
    void serviceErrorsBecomeGenericToolFailures() {
        when(dashboard.summary()).thenThrow(new IllegalStateException("sensitive internal detail"));

        java.io.IOException failure = assertThrows(java.io.IOException.class, tools::getOwnerOperationsSummary);

        assertEquals("Owner operations data is temporarily unavailable", failure.getMessage());
        assertFalse(failure.getMessage().contains("sensitive internal detail"));
    }

    @Test
    void exposesExpectedReadOnlyTools() {
        List<Method> methods = Arrays.stream(OwnerOperationsMcpTools.class.getDeclaredMethods())
                .filter(method -> method.isAnnotationPresent(McpTool.class))
                .toList();

        assertEquals(List.of("get_owner_activity", "get_owner_daily_station_report", "get_owner_operations_summary",
                        "get_owner_station_detail", "list_owner_equipment_attention", "list_owner_stations",
                        "list_owner_support_tickets"),
                methods.stream().map(method -> method.getAnnotation(McpTool.class).name()).sorted().toList());
        assertTrue(methods.stream().allMatch(method -> method.getAnnotation(McpTool.class)
                .annotations().readOnlyHint()));
        assertTrue(methods.stream().noneMatch(method -> method.getAnnotation(McpTool.class)
                .annotations().destructiveHint()));
    }

    @Test
    void dailyToolsValidateInputsAndPassDateStationAndPage() throws Exception {
        tools.getOwnerDailyStationReport("2026-12-02", " ST-01 ", 2);
        tools.listOwnerSupportTickets(null, null, null);

        verify(dailyData).dailyReport(LocalDate.of(2026, 12, 2), "ST-01", 2, 20);
        verify(dailyData).supportTickets(null, null, 1, 20);
        assertThrows(IllegalArgumentException.class, () -> tools.getOwnerDailyStationReport("2026-02-30", null, null));
        assertThrows(IllegalArgumentException.class, () -> tools.listOwnerSupportTickets(null, null, 0));
        assertThrows(IllegalArgumentException.class, () -> tools.listOwnerSupportTickets(null, "ST 01", 1));
    }

    @Test
    void stationListPagesAndRejectsInvalidArguments() throws Exception {
        Instant now = Instant.parse("2026-11-17T10:00:00Z");
        when(dashboard.stations(null, "30d", 2, 20)).thenReturn(new OwnerDashboardStationPageResponse(
                now, "30d", now, now, List.of(), 2, 20, 45));

        OwnerOperationsMcpTools.StationList result = tools.listOwnerStations("30D", 2);

        assertTrue(result.hasMore());
        assertEquals(3, result.nextPage());
        assertThrows(IllegalArgumentException.class, () -> tools.listOwnerStations("90d", null));
        assertThrows(IllegalArgumentException.class, () -> tools.listOwnerStations(null, 0));
        assertThrows(IllegalArgumentException.class, () -> tools.getOwnerStationDetail("bad code!", null));
    }

    @Test
    void stationDetailResolvesCodeWithinOwnerScopeOnly() throws Exception {
        UUID stationId = UUID.randomUUID();
        Instant now = Instant.parse("2026-11-17T10:00:00Z");
        OwnerDashboardStationPageResponse.Station row = new OwnerDashboardStationPageResponse.Station(
                stationId, "ST-01", "Station 01", "ACTIVE", 4, 2, 1, 1, 3);
        when(dashboard.stations(null, "7d", 1, 20)).thenReturn(new OwnerDashboardStationPageResponse(
                now, "7d", now, now, List.of(row), 1, 20, 1));
        when(dashboard.stations(stationId, "30d", 1, 1)).thenReturn(new OwnerDashboardStationPageResponse(
                now, "30d", now, now, List.of(row), 1, 1, 1));
        when(dashboard.activity(stationId, "30d")).thenReturn(new OwnerDashboardActivityResponse(
                now, "Asia/Ho_Chi_Minh", "30d", now, now, 3, 2, Map.of("CONFIRMED", 2L),
                List.of(new OwnerDashboardActivityResponse.DailyActivity(LocalDate.of(2026, 11, 17), 3))));
        when(dashboard.attention(stationId, "EQUIPMENT", 1, 20)).thenReturn(new OwnerDashboardAttentionPageResponse(
                now, "EQUIPMENT", List.of(), 1, 20, 0));

        OwnerOperationsMcpTools.StationDetail detail = tools.getOwnerStationDetail("st-01", "30d");

        assertEquals("ST-01", detail.station().stationCode());
        assertEquals(3, detail.activity().sessionsStarted());
        assertFalse(recordHasField(OwnerOperationsMcpTools.StationDetail.class, "stationId"));
        IllegalArgumentException unknown = assertThrows(IllegalArgumentException.class,
                () -> tools.getOwnerActivity("ST-99", null));
        assertTrue(unknown.getMessage().contains("No station"));
    }

    @Test
    void promptsReferenceRegisteredTools() {
        assertTrue(tools.dailyOperationsBriefing().contains("get_owner_operations_summary"));
        assertTrue(tools.stationMaintenanceReview("ST-01").contains("get_owner_station_detail"));
        assertThrows(IllegalArgumentException.class, () -> tools.stationMaintenanceReview("x y"));
    }

    @Test
    void outputRecordsHaveNoNullablePrimitivesBecauseTheGeneratedSchemaRejectsNull() {
        for (Class<?> type : OwnerOperationsMcpTools.class.getDeclaredClasses()) {
            if (!type.isRecord()) continue;
            for (var component : type.getRecordComponents()) {
                Class<?> t = component.getType();
                assertFalse(Number.class.isAssignableFrom(t) && t != BigDecimal.class || t == Boolean.class,
                        type.getSimpleName() + "." + component.getName() + " must be a primitive");
            }
        }
    }

    private static boolean recordHasField(Class<?> type, String fieldName) {
        return List.of(type.getRecordComponents()).stream()
                .anyMatch(component -> fieldName.equals(component.getName()));
    }
}
