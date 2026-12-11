use std::io::BufReader;

use image::DynamicImage;
use rand::{Rng, RngExt, SeedableRng};

fn main() {
    // hey, I am doing this on short notice allow me some garbage code
    let mut prog_path = std::env::current_exe().unwrap();
    prog_path.pop();
    prog_path.pop();
    prog_path.pop();
    prog_path.pop();
    prog_path.pop();
    prog_path.push("handout/scrombled.png");

    let input = BufReader::new(std::fs::File::open(prog_path).unwrap());
    let scrombled = image::load(input, image::ImageFormat::Png).unwrap();

    for secs in 0..10_000_i64 {
        let mut seed = [0; 32];
        seed[0..8].copy_from_slice(&secs.to_be_bytes()[..]);

        let mut rng = rand::rngs::StdRng::from_seed(seed);

        let iterations = rng.random_range(1..1000);
        if iterations == 267 {
            println!("Found candidate @ secs={secs}");
            save_candidate_image(secs, &mut rng, &scrombled);
        }
    }
}

fn save_candidate_image(secs: i64, rng: &mut impl Rng, image: &DynamicImage) {
    let mut image = image.to_rgb8();
    let mut output_image = image.clone();

    let width = image.width();
    let height = image.height();

    let iterations = 267;
    let offset_x = rng.random_range(0..width) as i64;
    let offset_y = rng.random_range(0..height) as i64;
    for _ in 0..iterations {
        for x in 0..width as i64 {
            for y in 0..height as i64 {
                let mut _x = x;
                let mut _y = y;
                _y = (_y + offset_x * _x).rem_euclid(height as i64);
                _x = (_x + offset_y * _y).rem_euclid(width as i64);
                output_image[(_x as u32, _y as u32)] = image[(x as u32, y as u32)];
            }
        }

        std::mem::swap(&mut image, &mut output_image);
    }

    let mut output = std::fs::File::create(&format!("cands/image_{secs}.png")).unwrap();
    output_image
        .write_to(&mut output, image::ImageFormat::Png)
        .unwrap();
}
