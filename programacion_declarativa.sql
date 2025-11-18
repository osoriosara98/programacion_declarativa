CREATE TABLE moneda (
    id SERIAL PRIMARY KEY,
    moneda VARCHAR(100),
    sigla VARCHAR(5),
    simbolo VARCHAR(5),
    emisor VARCHAR(100),
    imagen BYTEA
);

CREATE TABLE cambiodiario (
    idmoneda INT REFERENCES moneda(id),
    fecha DATE,
    cambio FLOAT,
    PRIMARY KEY(idmoneda, fecha)
);

CREATE TABLE pais (
    id SERIAL PRIMARY KEY,
    pais VARCHAR(50),
    codigoalfa2 VARCHAR(5),
    codigoalfa3 VARCHAR(5),
    idmoneda INT REFERENCES moneda(id),
    mapa BYTEA,
    bandera BYTEA
);


CREATE FUNCTION get_or_create_moneda(
    p_sigla VARCHAR,
    p_moneda VARCHAR DEFAULT NULL
) RETURNS INT AS $$
DECLARE
    v_id INT;
BEGIN
    SELECT id INTO v_id
    FROM moneda
    WHERE sigla = p_sigla;

    IF v_id IS NULL THEN
        INSERT INTO moneda (moneda, sigla)
        VALUES (COALESCE(p_moneda, p_sigla), p_sigla)
        RETURNING id INTO v_id;
    END IF;

    RETURN v_id;
END;
$$ LANGUAGE plpgsql;
CREATE FUNCTION upsert_cambio(
    p_idmoneda INT,
    p_fecha DATE,
    p_cambio FLOAT
) RETURNS VOID AS $$
BEGIN
    INSERT INTO cambiodiario(idmoneda, fecha, cambio)
    VALUES (p_idmoneda, p_fecha, p_cambio)
    ON CONFLICT (idmoneda, fecha)
    DO UPDATE SET cambio = EXCLUDED.cambio;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    monedas TEXT[] := ARRAY['USD', 'EUR', 'COP', 'MXN'];
    m TEXT;
    v_id INT;
    d DATE := (CURRENT_DATE - INTERVAL '60 days')::DATE;
    end_date DATE := CURRENT_DATE;
BEGIN
    FOREACH m IN ARRAY monedas LOOP
        
        v_id := get_or_create_moneda(m);

        WHILE d <= end_date LOOP
            PERFORM upsert_cambio(v_id, d, (random() * 500)::FLOAT);
            d := d + INTERVAL '1 day';
        END LOOP;

        -- reiniciar fecha para la siguiente moneda
        d := (CURRENT_DATE - INTERVAL '60 days')::DATE;

    END LOOP;
END$$;


