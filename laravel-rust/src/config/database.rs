use laravel::config::database::{ConnectionConfig, Database};
use laravel::config::{self, Env};

#[config::section]
fn database(env: &Env) -> Database {
    let mut database = Database::default();

    database.add_connection(
        "postgres",
        ConnectionConfig::new(env.require::<String>("DATABASE_URL"))
            .max_connections(env.get("POOL_SIZE").unwrap_or(10)),
    );

    database
}
