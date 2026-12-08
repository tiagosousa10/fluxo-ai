-- Executar após schema.sql num banco de teste, com ON_ERROR_STOP=1.
BEGIN;
SET LOCAL search_path = sales_coach, public;

DO $$
DECLARE
    org bigint;
    other_org bigint;
    rep bigint;
    buyer bigint;
    other_buyer bigint;
    supplier bigint;
    product bigint;
    invoice bigint;
    total numeric;
BEGIN
    INSERT INTO organizations (name, timezone, currency)
        VALUES ('Teste', 'Europe/Lisbon', 'EUR') RETURNING id INTO org;
    INSERT INTO organizations (name, timezone, currency)
        VALUES ('Outra', 'Europe/Lisbon', 'EUR') RETURNING id INTO other_org;
    INSERT INTO consultants (organization_id, auth_issuer, auth_subject, name)
        VALUES (org, 'test', 'rep', 'Consultor') RETURNING id INTO rep;
    INSERT INTO customers (organization_id, external_code, name)
        VALUES (org, 'C1', 'Cliente') RETURNING id INTO buyer;
    INSERT INTO customers (organization_id, external_code, name)
        VALUES (other_org, 'C2', 'Outro') RETURNING id INTO other_buyer;
    INSERT INTO customer_assignments
        (organization_id, customer_id, consultant_id, valid_from)
        VALUES (org, buyer, rep, '2026-01-01T00:00:00Z');

    BEGIN
        INSERT INTO customer_assignments
            (organization_id, customer_id, consultant_id, valid_from)
            VALUES (org, buyer, rep, '2026-02-01T00:00:00Z');
        RAISE EXCEPTION 'Carteira sobreposta aceita';
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO visits (organization_id, customer_id, consultant_id, starts_at)
            VALUES (org, other_buyer, rep, CURRENT_TIMESTAMP);
        RAISE EXCEPTION 'Referencia entre organizacoes aceita';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    INSERT INTO suppliers (organization_id, external_code, name)
        VALUES (org, 'F1', 'Fornecedor') RETURNING id INTO supplier;
    INSERT INTO products (organization_id, supplier_id, sku, name)
        VALUES (org, supplier, 'P1', 'Produto') RETURNING id INTO product;
    INSERT INTO sales (organization_id, external_code, customer_id, consultant_id,
                       status, invoiced_at, currency, gross_amount, discount_amount)
        VALUES (org, 'V1', buyer, rep, 'invoiced', '2026-01-15T12:00:00Z',
                'EUR', 100, 10) RETURNING id INTO invoice;
    INSERT INTO sale_items
        (organization_id, sale_id, product_id, line_number, quantity, unit_price, discount_amount)
        VALUES (org, invoice, product, 1, 1, 50, 5),
               (org, invoice, product, 2, 1, 50, 5);
    INSERT INTO sales_returns
        (organization_id, sale_id, external_code, recognized_at, status, net_amount)
        VALUES (org, invoice, 'R1', '2026-02-01T12:00:00Z', 'posted', 20),
               (org, invoice, 'R2', '2026-02-02T12:00:00Z', 'draft', 5);

    SELECT sum(amount) INTO total FROM revenue_events WHERE organization_id = org;
    IF total IS DISTINCT FROM 70::numeric THEN
        RAISE EXCEPTION 'Receita total incorreta: %', total;
    END IF;
    SELECT sum(amount) INTO total FROM revenue_events
        WHERE organization_id = org AND occurred_at < '2026-02-01T00:00:00Z';
    IF total IS DISTINCT FROM 90::numeric THEN
        RAISE EXCEPTION 'Receita de janeiro incorreta: %', total;
    END IF;

    INSERT INTO sales_goals (organization_id, consultant_id, currency, starts_on, ends_on, target_amount)
        VALUES (org, rep, 'EUR', '2026-01-01', '2026-02-01', 100);
    BEGIN
        INSERT INTO sales_goals (organization_id, consultant_id, currency, starts_on, ends_on, target_amount)
            VALUES (org, rep, 'EUR', '2026-01-15', '2026-02-15', 100);
        RAISE EXCEPTION 'Meta sobreposta aceita';
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO discount_policies
            (organization_id, supplier_id, name, valid_from, currency, max_discount_pct)
            VALUES (org, supplier, 'Invalida', CURRENT_TIMESTAMP, 'EUR', 101);
        RAISE EXCEPTION 'Desconto acima de 100 aceito';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    RAISE NOTICE 'OK: receita, devolucoes, carteira, metas, descontos e isolamento referencial';
END;
$$;
ROLLBACK;
