-- Provas das lacunas de importação descritas em README.md e docs/mapeamento.md.
-- Só em banco de teste: todas as escritas são revertidas; sequências avançam.
-- Se uma futura migração fechar uma lacuna, atualizar este diagnóstico.
BEGIN;
SET LOCAL search_path = sales_coach, public;

DO $$
DECLARE
    org bigint;
    rep bigint;
    buyer bigint;
    supplier bigint;
    product bigint;
    invoice bigint;
    total numeric;
BEGIN
    INSERT INTO organizations (name, timezone, currency)
        VALUES ('Lacunas sintéticas', 'Europe/Lisbon', 'EUR') RETURNING id INTO org;
    INSERT INTO consultants (organization_id, auth_issuer, auth_subject, name)
        VALUES (org, 'test', 'gaps', 'Consultor de teste') RETURNING id INTO rep;
    INSERT INTO customers (organization_id, external_code, name)
        VALUES (org, 'G-C1', 'Cliente de teste') RETURNING id INTO buyer;
    INSERT INTO suppliers (organization_id, external_code, name)
        VALUES (org, 'G-F1', 'Fornecedor de teste') RETURNING id INTO supplier;
    INSERT INTO products (organization_id, supplier_id, sku, name)
        VALUES (org, supplier, 'G-P1', 'Produto de teste') RETURNING id INTO product;
    INSERT INTO sales (organization_id, external_code, customer_id, consultant_id,
                       status, invoiced_at, currency, gross_amount)
        VALUES (org, 'G-V1', buyer, rep, 'invoiced', '2026-01-15T12:00:00Z',
                'EUR', 100) RETURNING id INTO invoice;
    INSERT INTO sale_items
        (organization_id, sale_id, product_id, line_number, quantity, unit_price)
        VALUES (org, invoice, product, 1, 1, 40);
    SELECT sum(net_amount) INTO total FROM sale_items WHERE sale_id = invoice;
    IF total IS DISTINCT FROM 40::numeric THEN
        RAISE EXCEPTION 'Fixture de divergência de itens inesperada: %', total;
    END IF;
    RAISE NOTICE 'GAP-01: cabeçalho faturado 100 e itens 40 aceites; reconciliação não garantida pelo DDL';

    INSERT INTO sales_returns
        (organization_id, sale_id, external_code, recognized_at, status, net_amount)
        VALUES (org, invoice, 'G-R1', '2026-02-01T12:00:00Z', 'posted', 60),
               (org, invoice, 'G-R2', '2026-02-02T12:00:00Z', 'posted', 60);
    SELECT sum(amount) INTO total FROM revenue_events WHERE sale_id = invoice;
    IF total IS DISTINCT FROM (-20)::numeric THEN
        RAISE EXCEPTION 'Fixture de excesso de devoluções inesperada: %', total;
    END IF;
    RAISE NOTICE 'GAP-02: devoluções contabilizadas 120 sobre venda 100 aceites; saldo -20';

    UPDATE sales SET currency = 'USD', gross_amount = 200 WHERE id = invoice;
    SELECT sum(amount) INTO total FROM revenue_events
        WHERE sale_id = invoice AND currency = 'USD';
    IF total IS DISTINCT FROM 80::numeric THEN
        RAISE EXCEPTION 'Fixture de mutação financeira inesperada: %', total;
    END IF;
    RAISE NOTICE 'GAP-03: venda faturada alterada para 200 USD; devoluções passam a herdar USD';
END;
$$;
ROLLBACK;

-- Nenhum cenário, incluindo verify.sql, pode deixar dados persistidos.
DO $$
DECLARE
    table_name text;
    row_count bigint;
BEGIN
    FOR table_name IN
        SELECT tablename FROM pg_tables WHERE schemaname = 'sales_coach'
    LOOP
        EXECUTE format('SELECT count(*) FROM sales_coach.%I', table_name) INTO row_count;
        IF row_count <> 0 THEN
            RAISE EXCEPTION 'Dados persistidos inesperados em %: %', table_name, row_count;
        END IF;
    END LOOP;
    RAISE NOTICE 'ROLLBACK_CHECK: todas as tabelas estão vazias';
END;
$$;
