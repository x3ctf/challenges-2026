use std::{io::BufReader, time::Instant};

use rand::{RngExt, SeedableRng};

fn main() {
    let input_filename = std::env::args().nth(1).expect("dumbass <3");
    let output_filename = std::env::args().nth(2).expect("dumbass <3");

    let input = BufReader::new(std::fs::File::open(&input_filename).unwrap());
    let dyn_image = image::load(input, image::ImageFormat::Png).unwrap();

    let mut image = dyn_image.to_rgb8();
    let mut output_image = image.clone();
    let width = image.width();
    let height = image.height();

    // hehe
    let (secs, nanos): (i64, u64) = unsafe { std::mem::transmute(Instant::now()) };
    let mut seed = [0; 32];
    seed[0..8].copy_from_slice(&nanos.to_be_bytes()[..]);
    // we do a little bugging
    seed[0..8].copy_from_slice(&secs.to_be_bytes()[..]);

    let mut rng = rand::rngs::StdRng::from_seed(seed);

    let iterations = rng.random_range(1..1000);
    let offset_x = rng.random_range(0..width) as i64;
    let offset_y = rng.random_range(0..height) as i64;
    for _ in 0..iterations {
        for x in 0..width as i64 {
            for y in 0..height as i64 {
                let mut _x = x;
                let mut _y = y;
                _y = (_y + offset_x * _x).rem_euclid(height as i64);
                _x = (_x + offset_y * _y).rem_euclid(width as i64);
                output_image[(x as u32, y as u32)] = image[(_x as u32, _y as u32)];
            }
        }

        std::mem::swap(&mut image, &mut output_image);
    }

    let mut output = std::fs::File::create(&output_filename).unwrap();
    output_image
        .write_to(&mut output, image::ImageFormat::Png)
        .unwrap();

    println!("Scrombled {input_filename} into {output_filename} with {iterations} times")
}
