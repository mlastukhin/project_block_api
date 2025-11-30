CREATE TABLE clients (
    id VARCHAR(64) PRIMARY KEY,
    name VARCHAR(255),
    status VARCHAR(32)
);

CREATE TABLE payments_client_blocks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_id VARCHAR(64) NOT NULL,
    type VARCHAR(32) NOT NULL CHECK (type IN ('FRAUD', 'WRONG_DETAILS')),
    reason TEXT NOT NULL,
    metadata JSONB,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by VARCHAR(128) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deactivated_by VARCHAR(128),
    deactivated_at TIMESTAMP,
    expires_at TIMESTAMP,
    source VARCHAR(128) DEFAULT 'MANUAL',

    FOREIGN KEY (client_id) REFERENCES clients(id)
);

CREATE INDEX idx_blocks_client_active ON payments_client_blocks(client_id, active);
CREATE INDEX idx_blocks_type ON payments_client_blocks(type);
CREATE INDEX idx_blocks_expires ON payments_client_blocks(expires_at) WHERE active = true;

CREATE VIEW client_block_status AS
SELECT
    client_id,
    EXISTS (
        SELECT 1 FROM payments_client_blocks
        WHERE client_id = c.id AND active = true
        AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP)
    ) as is_blocked,
    ARRAY_AGG(DISTINCT type) as active_block_types
FROM clients c
LEFT JOIN payments_client_blocks pcb ON c.id = pcb.client_id
    AND pcb.active = true
    AND (pcb.expires_at IS NULL OR pcb.expires_at > CURRENT_TIMESTAMP)
GROUP BY c.id;