package com.thang.chargeops.station.mcp;

import com.thang.chargeops.station.dto.dashboard.OwnerDashboardActivityResponse;
import com.thang.chargeops.station.dto.dashboard.OwnerDashboardAttentionPageResponse;
import com.thang.chargeops.station.dto.dashboard.OwnerDashboardStationPageResponse;
import com.thang.chargeops.station.dto.station.response.OwnerOperationsSummaryResponse;
import com.thang.chargeops.station.service.OwnerDashboardService;
import org.springframework.ai.mcp.annotation.McpArg;
import org.springframework.ai.mcp.annotation.McpPrompt;
import org.springframework.ai.mcp.annotation.McpTool;
import org.springframework.ai.mcp.annotation.McpToolParam;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

@Component
@ConditionalOnProperty(prefix = "spring.ai.mcp.server", name = "enabled", havingValue = "true")
public class OwnerOperationsMcpTools {

    static final int PAGE_SIZE = 20;
    static final int MAX_PAGE = 50;
    private static final Pattern STATION_CODE = Pattern.compile("[A-Za-z0-9_-]{1,64}");
    private static final String UNAVAILABLE = "Owner operations data is temporarily unavailable";

    private final OwnerDashboardService dashboardService;
    private final OwnerMcpDailyData dailyData;

    public OwnerOperationsMcpTools(OwnerDashboardService dashboardService, OwnerMcpDailyData dailyData) {
        this.dashboardService = dashboardService;
        this.dailyData = dailyData;
    }

    // ---------------------------------------------------------------- tools

    @McpTool(name = "get_owner_operations_summary",
            description = "Summarize the authenticated owner's stored station and equipment status. Does not include live charger heartbeat telemetry.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public OperationsSummary getOwnerOperationsSummary() throws IOException {
        return guarded(() -> {
            OwnerOperationsSummaryResponse source = dashboardService.summary();
            return new OperationsSummary(source.generatedAt(), source.date(), source.timezone(),
                    source.stations().totalStations(), source.stations().activeStations(),
                    source.stations().visibleToDrivers(), source.stations().pendingApproval(),
                    source.stations().onlineChargePoints(), source.stations().totalChargePoints(),
                    source.hardware().totalConnectors(), source.hardware().availableConnectors(),
                    source.hardware().chargingConnectors(), source.hardware().offlineConnectors(),
                    source.hardware().unavailableConnectors(), source.hardware().sessionsToday(),
                    source.hardware().averageUtilizationPercent());
        });
    }

    @McpTool(name = "list_owner_stations",
            description = "List the authenticated owner's stations (20 per page) with stored operating and equipment counts "
                    + "for the chosen period. When hasMore is true, call again with page set to nextPage. No internal station IDs are returned.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public StationList listOwnerStations(
            @McpToolParam(required = false, description = "Activity period: 7d (default) or 30d") String period,
            @McpToolParam(required = false, description = "Page number starting at 1 (default 1, max 50)") Integer page)
            throws IOException {
        String safePeriod = period(period);
        int safePage = page(page);
        return guarded(() -> {
            OwnerDashboardStationPageResponse source = dashboardService.stations(null, safePeriod, safePage, PAGE_SIZE);
            List<Station> items = source.items().stream().map(OwnerOperationsMcpTools::toStation).toList();
            int next = nextPage(safePage, source.total());
            return new StationList(source.generatedAt(), source.period(), source.total(), safePage,
                    next > 0, next, items);
        });
    }

    @McpTool(name = "list_owner_equipment_attention",
            description = "List equipment alerts (20 per page) for the authenticated owner's stations, optionally for one "
                    + "station code. Excludes tickets, license data, customer details and internal identifiers.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public EquipmentAttentionList listOwnerEquipmentAttention(
            @McpToolParam(required = false, description = "Optional station code from list_owner_stations") String stationCode,
            @McpToolParam(required = false, description = "Page number starting at 1 (default 1, max 50)") Integer page)
            throws IOException {
        int safePage = page(page);
        String code = optionalStationCode(stationCode);
        return guarded(() -> {
            UUID stationId = code == null ? null : resolveStationId(code);
            OwnerDashboardAttentionPageResponse source =
                    dashboardService.attention(stationId, "EQUIPMENT", safePage, PAGE_SIZE);
            int next = nextPage(safePage, source.total());
            return new EquipmentAttentionList(source.generatedAt(), source.total(), safePage,
                    next > 0, next, toAttention(source));
        });
    }

    @McpTool(name = "get_owner_station_detail",
            description = "Detail for one station owned by the authenticated owner: stored connector counts, sessions in the "
                    + "period, daily session trend, bookings by status and up to 20 open equipment alerts. "
                    + "Stored data only, not live heartbeat telemetry.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public StationDetail getOwnerStationDetail(
            @McpToolParam(description = "Station code from list_owner_stations") String stationCode,
            @McpToolParam(required = false, description = "Activity period: 7d (default) or 30d") String period)
            throws IOException {
        String code = requiredStationCode(stationCode);
        String safePeriod = period(period);
        return guarded(() -> {
            UUID stationId = resolveStationId(code);
            OwnerDashboardStationPageResponse stationPage = dashboardService.stations(stationId, safePeriod, 1, 1);
            if (stationPage.items().isEmpty()) throw new UnknownStationException();
            OwnerDashboardActivityResponse activity = dashboardService.activity(stationId, safePeriod);
            OwnerDashboardAttentionPageResponse attention =
                    dashboardService.attention(stationId, "EQUIPMENT", 1, PAGE_SIZE);
            return new StationDetail(stationPage.generatedAt(), safePeriod, activity.timezone(),
                    toStation(stationPage.items().getFirst()), toActivity(activity),
                    attention.total(), toAttention(attention));
        });
    }

    @McpTool(name = "get_owner_activity",
            description = "Charging session and booking activity for the authenticated owner across all stations, or one "
                    + "station code: totals, bookings by status and a daily session trend for 7d or 30d.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public ActivityReport getOwnerActivity(
            @McpToolParam(required = false, description = "Optional station code from list_owner_stations") String stationCode,
            @McpToolParam(required = false, description = "Activity period: 7d (default) or 30d") String period)
            throws IOException {
        String code = optionalStationCode(stationCode);
        String safePeriod = period(period);
        return guarded(() -> {
            UUID stationId = code == null ? null : resolveStationId(code);
            OwnerDashboardActivityResponse source = dashboardService.activity(stationId, safePeriod);
            return new ActivityReport(source.generatedAt(), source.timezone(), code == null ? "ALL_STATIONS" : code,
                    toActivity(source));
        });
    }

    @McpTool(name = "get_owner_daily_station_report",
            description = "Report scheduled bookings and newly created support tickets by station and current status "
                    + "for one Vietnam calendar date. Includes owned stations with zero activity; 20 stations per page.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public OwnerMcpDailyData.DailyStationReport getOwnerDailyStationReport(
            @McpToolParam(required = false, description = "Date in YYYY-MM-DD, defaults to today in Vietnam") String date,
            @McpToolParam(required = false, description = "Optional station code from list_owner_stations") String stationCode,
            @McpToolParam(required = false, description = "Page number starting at 1; follow nextPage when hasMore is true") Integer page)
            throws IOException {
        LocalDate day = reportDate(date);
        String code = optionalStationCode(stationCode);
        int number = reportPage(page);
        return guarded(() -> dailyData.dailyReport(day, code, number, PAGE_SIZE));
    }

    @McpTool(name = "list_owner_support_tickets",
            description = "List support tickets created on one Vietnam calendar date at the authenticated owner's "
                    + "stations. Returns ticket codes, station, current status, category, priority and creation time; "
                    + "20 tickets per page.",
            generateOutputSchema = true,
            annotations = @McpTool.McpAnnotations(readOnlyHint = true, destructiveHint = false,
                    idempotentHint = true, openWorldHint = false))
    public OwnerMcpDailyData.SupportTicketList listOwnerSupportTickets(
            @McpToolParam(required = false, description = "Creation date in YYYY-MM-DD, defaults to today in Vietnam") String date,
            @McpToolParam(required = false, description = "Optional station code from list_owner_stations") String stationCode,
            @McpToolParam(required = false, description = "Page number starting at 1; follow nextPage when hasMore is true") Integer page)
            throws IOException {
        LocalDate day = reportDate(date);
        String code = optionalStationCode(stationCode);
        int number = reportPage(page);
        return guarded(() -> dailyData.supportTickets(day, code, number, PAGE_SIZE));
    }

    private static LocalDate reportDate(String date) {
        if (date == null) return null;
        try {
            if (date.length() == 10) {
                LocalDate day = LocalDate.parse(date);
                if (day.getYear() >= 1) return day;
            }
        } catch (DateTimeParseException ignored) {
            // Report the same validation error for invalid dates and formats.
        }
        throw new IllegalArgumentException("date must be a valid date in YYYY-MM-DD format");
    }

    private static int reportPage(Integer page) {
        if (page == null) return 1;
        if (page < 1) throw new IllegalArgumentException("page must be at least 1");
        return page;
    }

    // -------------------------------------------------------------- prompts

    @McpPrompt(name = "daily_operations_briefing",
            title = "Daily operations briefing",
            description = "Morning briefing of the owner's stations: health, equipment alerts and activity trend.")
    public String dailyOperationsBriefing() {
        return """
                Prepare a short daily operations briefing for my ChargeOps stations.
                1. Call get_owner_operations_summary for today's totals.
                2. Call list_owner_equipment_attention and group alerts by station and reason.
                3. Call get_owner_activity with period 7d and compare today with the weekly trend.
                4. Call list_owner_stations (continue while hasMore is true) and name stations with connectorsNeedingCheck > 0 \
                or no sessions in the period.
                Finish with at most 5 prioritized actions. Say clearly that equipment status is stored data, \
                not live heartbeat telemetry, and do not invent figures that the tools did not return.""";
    }

    @McpPrompt(name = "station_maintenance_review",
            title = "Station maintenance review",
            description = "Review one station's equipment alerts and usage to decide what maintenance to schedule.")
    public String stationMaintenanceReview(
            @McpArg(name = "stationCode", description = "Station code to review", required = true) String stationCode) {
        String code = requiredStationCode(stationCode);
        return """
                Review maintenance needs for my ChargeOps station %s.
                1. Call get_owner_station_detail with stationCode %s and period 30d.
                2. Explain each open equipment alert, how long it has been open and its likely impact on sessions.
                3. Compare the daily session trend before and after the oldest alert.
                Recommend what to inspect first and what can wait. ChargeOps tools are read-only: \
                describe actions for me to take, do not claim they were performed.""".formatted(code, code);
    }

    // -------------------------------------------------------------- helpers

    private UUID resolveStationId(String stationCode) {
        for (int page = 1; page <= MAX_PAGE; page++) {
            OwnerDashboardStationPageResponse source = dashboardService.stations(null, "7d", page, PAGE_SIZE);
            for (OwnerDashboardStationPageResponse.Station row : source.items()) {
                if (stationCode.equalsIgnoreCase(row.stationCode())) return row.stationId();
            }
            if (source.items().size() < PAGE_SIZE || (long) page * PAGE_SIZE >= source.total()) break;
        }
        throw new UnknownStationException();
    }

    private static String period(String period) {
        if (period == null || period.isBlank()) return "7d";
        String normalized = period.trim().toLowerCase(Locale.ROOT);
        if (!normalized.equals("7d") && !normalized.equals("30d")) {
            throw new IllegalArgumentException("period must be 7d or 30d");
        }
        return normalized;
    }

    private static int page(Integer page) {
        if (page == null) return 1;
        if (page < 1 || page > MAX_PAGE) throw new IllegalArgumentException("page must be between 1 and " + MAX_PAGE);
        return page;
    }

    private static String optionalStationCode(String stationCode) {
        return stationCode == null || stationCode.isBlank() ? null : requiredStationCode(stationCode);
    }

    private static String requiredStationCode(String stationCode) {
        if (stationCode == null || !STATION_CODE.matcher(stationCode.trim()).matches()) {
            throw new IllegalArgumentException("stationCode must be a station code from list_owner_stations");
        }
        return stationCode.trim();
    }

    /** Next page number, or 0 when there is none. Never null: the generated output schema has no nullable integers. */
    private static int nextPage(int page, long total) {
        return (long) page * PAGE_SIZE < total && page < MAX_PAGE ? page + 1 : 0;
    }

    private static Station toStation(OwnerDashboardStationPageResponse.Station row) {
        return new Station(row.stationCode(), row.stationName(), row.status(),
                row.totalConnectors(), row.availableConnectors(), row.chargingConnectors(),
                row.connectorsNeedingCheck(), row.sessionsStarted());
    }

    private static List<EquipmentAttention> toAttention(OwnerDashboardAttentionPageResponse source) {
        return source.items().stream()
                .map(row -> new EquipmentAttention(row.code(), row.stationName(), row.reasonCode(),
                        row.status(), row.occurredAt()))
                .toList();
    }

    private static Activity toActivity(OwnerDashboardActivityResponse source) {
        List<DailySessions> daily = source.daily().stream()
                .map(day -> new DailySessions(day.date(), day.sessionsStarted())).toList();
        return new Activity(source.period(), source.from(), source.to(), source.sessionsStarted(),
                source.bookingsScheduled(), source.bookingsByStatus(), daily);
    }

    private static <T> T guarded(DataCall<T> call) throws IOException {
        try {
            return call.get();
        } catch (UnknownStationException failure) {
            throw new IllegalArgumentException("No station with this code belongs to the authenticated owner");
        } catch (RuntimeException failure) {
            throw new IOException(UNAVAILABLE);
        }
    }

    @FunctionalInterface
    private interface DataCall<T> {
        T get();
    }

    private static final class UnknownStationException extends RuntimeException {
        UnknownStationException() {
            super(null, null, false, false);
        }
    }

    // -------------------------------------------------------------- records

    public record OperationsSummary(Instant generatedAt, LocalDate date, String timezone,
                                    long totalStations, long activeStations, long visibleToDrivers,
                                    long pendingApproval, long onlineChargePoints, long totalChargePoints,
                                    long totalConnectors, long availableConnectors, long chargingConnectors,
                                    long offlineConnectors, long unavailableConnectors, long sessionsToday,
                                    BigDecimal averageUtilizationPercent) {}

    public record StationList(Instant generatedAt, String period, long total,
                              int page, boolean hasMore, int nextPage, List<Station> items) {}

    public record Station(String stationCode, String stationName, String status,
                          long totalConnectors, long availableConnectors, long chargingConnectors,
                          long connectorsNeedingCheck, long sessionsStarted) {}

    public record EquipmentAttentionList(Instant generatedAt, long total,
                                         int page, boolean hasMore, int nextPage, List<EquipmentAttention> items) {}

    public record EquipmentAttention(String code, String stationName, String reasonCode,
                                     String status, Instant occurredAt) {}

    public record StationDetail(Instant generatedAt, String period, String timezone, Station station,
                                Activity activity, long openEquipmentAlerts, List<EquipmentAttention> alerts) {}

    /** scope is a station code, or ALL_STATIONS when no station was requested. */
    public record ActivityReport(Instant generatedAt, String timezone, String scope, Activity activity) {}

    public record Activity(String period, Instant from, Instant to, long sessionsStarted, long bookingsScheduled,
                           Map<String, Long> bookingsByStatus, List<DailySessions> daily) {}

    public record DailySessions(LocalDate date, long sessionsStarted) {}
}
