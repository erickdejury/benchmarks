use laravel::config::Section;

#[derive(Clone, Section)]
pub struct Jwt {
    #[env("JWT_SECRET", required)]
    pub secret: String,
}
