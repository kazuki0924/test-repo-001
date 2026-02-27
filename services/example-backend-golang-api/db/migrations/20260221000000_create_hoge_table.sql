-- migrate:up
CREATE TABLE IF NOT EXISTS hoge (
    name TEXT NOT NULL
);

INSERT INTO hoge (name) VALUES ('huga');

-- migrate:down
DROP TABLE IF EXISTS hoge;
