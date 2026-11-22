-- Latest successful authenticated MCP initialize per owner. Stores only who and when:
-- no token, JSON-RPC payload, prompt, IP address, station data or tool output.
CREATE TABLE owner_mcp_connection (
    owner_profile_id uuid PRIMARY KEY,
    last_initialized_at timestamptz NOT NULL,

    CONSTRAINT fk_owner_mcp_connection_owner
        FOREIGN KEY (owner_profile_id) REFERENCES user_profile (id) ON DELETE CASCADE
);
