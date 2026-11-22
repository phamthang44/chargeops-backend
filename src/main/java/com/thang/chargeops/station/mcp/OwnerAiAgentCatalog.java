package com.thang.chargeops.station.mcp;

import org.springframework.ai.mcp.annotation.McpArg;
import org.springframework.ai.mcp.annotation.McpPrompt;
import org.springframework.ai.mcp.annotation.McpTool;
import org.springframework.ai.mcp.annotation.McpToolParam;

import java.lang.reflect.Method;
import java.lang.reflect.Parameter;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;

/**
 * Builds the owner-facing catalog from the annotations on {@link OwnerOperationsMcpTools}, so the
 * console can never list a tool or prompt the MCP server does not register. Names and argument
 * shapes only: friendly copy is localized by the console.
 */
public final class OwnerAiAgentCatalog {

    private OwnerAiAgentCatalog() {}

    public static Response build() {
        Method[] methods = OwnerOperationsMcpTools.class.getDeclaredMethods();
        List<Tool> tools = Arrays.stream(methods)
                .filter(method -> method.isAnnotationPresent(McpTool.class))
                .map(OwnerAiAgentCatalog::toTool)
                .sorted(Comparator.comparing(Tool::name))
                .toList();
        List<Prompt> prompts = Arrays.stream(methods)
                .filter(method -> method.isAnnotationPresent(McpPrompt.class))
                .map(OwnerAiAgentCatalog::toPrompt)
                .sorted(Comparator.comparing(Prompt::name))
                .toList();
        return new Response(tools, prompts);
    }

    private static Tool toTool(Method method) {
        McpTool tool = method.getAnnotation(McpTool.class);
        List<Argument> arguments = Arrays.stream(method.getParameters())
                .map(parameter -> {
                    McpToolParam meta = parameter.getAnnotation(McpToolParam.class);
                    return new Argument(parameter.getName(), meta == null || meta.required());
                })
                .toList();
        return new Tool(tool.name(), tool.annotations().readOnlyHint(), arguments);
    }

    private static Prompt toPrompt(Method method) {
        McpPrompt prompt = method.getAnnotation(McpPrompt.class);
        List<Argument> arguments = Arrays.stream(method.getParameters())
                .map(OwnerAiAgentCatalog::toPromptArgument)
                .toList();
        return new Prompt(prompt.name(), arguments);
    }

    private static Argument toPromptArgument(Parameter parameter) {
        McpArg meta = parameter.getAnnotation(McpArg.class);
        return meta == null
                ? new Argument(parameter.getName(), true)
                : new Argument(meta.name(), meta.required());
    }

    public record Response(List<Tool> tools, List<Prompt> prompts) {}

    public record Tool(String name, boolean readOnly, List<Argument> arguments) {}

    public record Prompt(String name, List<Argument> arguments) {}

    public record Argument(String name, boolean required) {}
}
