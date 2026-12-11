use crc_fast::crc32_iso_hdlc;
use rayon::prelude::*;
use std::{collections::HashMap, sync::Mutex};

fn main() {
    let crcs: [u32; 25] = [
        551918710, 1070225412, 4188267403, 347654221, 1198604714, 2023241783, 924118139,
        2064627204, 2054186572, 262858794, 3502173882, 438766625, 2555855207, 3191466351,
        2318077832, 4104470235, 2925624758, 4224177262, 462399551, 2022790832, 3365877834,
        1962424157, 1256785090, 2563956121, 252794338,
    ];

    let len_3_crc = 41547962;

    let map: Mutex<HashMap<u32, [u8; 4]>> = Mutex::new(HashMap::new());

    // eh its better than flat :shrug:
    (b' '..=b'~').into_par_iter().for_each(|a| {
        let mut buf = [a, 0, 0, 0];
        for b in b' '..=b'~' {
            buf[1] = b;
            for c in b' '..=b'~' {
                buf[2] = c;
                for d in b' '..=b'~' {
                    buf[3] = d;
                    let crc = crc_fast::crc32_iso_hdlc(&buf);
                    if crcs.iter().find(|crc_| **crc_ == crc).is_some() {
                        map.lock().unwrap().insert(crc, buf);
                    }
                }
            }
        }
    });

    let len_3 = (b' '..=b'~')
        .into_par_iter()
        .filter_map(|a| {
            let mut buf = [a, 0, 0];
            for b in b' '..=b'~' {
                buf[1] = b;
                for c in b' '..=b'~' {
                    buf[2] = c;
                    let crc = crc32_iso_hdlc(&buf);
                    if crc == len_3_crc {
                        return Some([buf[0], buf[1], buf[2]]);
                    }
                }
            }

            None
        })
        .find_any(|_| true)
        .unwrap();

    let map_ = map.lock().unwrap();
    println!("{{");
    for crc in crcs {
        println!("    {}: {:?},", crc, map_.get(&crc).unwrap());
    }
    println!("    {}: {:?},", len_3_crc, len_3);
    println!("}}");
}
