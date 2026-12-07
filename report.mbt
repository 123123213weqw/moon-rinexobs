///|
pub struct Availability {
  satellite : String
  code : String
  opportunities : Int32
  present : Int32
  missing : Int32
  loss_of_lock : Int32
  half_cycle : Int32
}

///|
/// LLI counts are observations carrying bit 0 or 1, not inferred physical slips.
pub fn ObservationFile::availability(
  self : ObservationFile,
) -> Array[Availability] {
  let rows : Map[String, Availability] = Map([])
  for epoch in self.epochs {
    if epoch.flag > 1 {
      continue
    }
    for satellite in epoch.satellites {
      for index, code in satellite.codes {
        let key = satellite.id + "/" + code
        let old = rows
          .get(key)
          .unwrap_or({
            satellite: satellite.id,
            code,
            opportunities: 0,
            present: 0,
            missing: 0,
            loss_of_lock: 0,
            half_cycle: 0,
          })
        let value = satellite.observations[index]
        let lli = value.lli.unwrap_or(0)
        rows[key] = {
          satellite: satellite.id,
          code,
          opportunities: old.opportunities + 1,
          present: old.present + (if value.value is Some(_) { 1 } else { 0 }),
          missing: old.missing + (if value.value is None { 1 } else { 0 }),
          loss_of_lock: old.loss_of_lock +
          (if code.has_prefix("L") && lli % 2 == 1 { 1 } else { 0 }),
          half_cycle: old.half_cycle +
          (if code.has_prefix("L") && lli / 2 % 2 == 1 { 1 } else { 0 }),
        }
      }
    }
  }
  let keys = rows.keys().collect()
  keys.sort()
  keys.map(fn(key) { rows[key] })
}

///|
pub fn ObservationFile::report_json(self : ObservationFile) -> Json {
  let normal = self.epochs.filter(fn(epoch) { epoch.flag <= 1 })
  let events = self.epochs.filter(fn(epoch) { epoch.flag > 1 })
  Json::object({
    "version": Json(self.version),
    "data_epochs": Json(normal.length()),
    "special_epochs": Json(events.length()),
    "satellite_records": Json(
      normal.fold(init=0, fn(count, epoch) { count + epoch.satellites.length() }),
    ),
    "availability": Json(
      self
      .availability()
      .map(fn(row) {
        Json::object({
          "satellite": Json(row.satellite),
          "code": Json(row.code),
          "opportunities": Json(row.opportunities),
          "present": Json(row.present),
          "missing": Json(row.missing),
          "lli_loss_of_lock": Json(row.loss_of_lock),
          "lli_half_cycle": Json(row.half_cycle),
        })
      }),
    ),
    "events": Json(
      events.map(fn(epoch) {
        Json::object({
          "time": match epoch.time {
            Some(t) => Json(t.spelling())
            None => Json::null()
          },
          "flag": Json(epoch.flag),
          "special_records": Json(epoch.records.length()),
          "cycle_slip_satellites": Json(epoch.satellites.length()),
        })
      }),
    ),
  })
}

///|
/// Structured original fields support independent reader comparisons.
pub fn ObservationFile::data_json(self : ObservationFile) -> Json {
  Json(
    self.epochs.map(fn(epoch) {
      Json::object({
        "time": match epoch.time {
          Some(t) => Json(t.spelling())
          None => Json::null()
        },
        "flag": Json(epoch.flag),
        "clock_offset": match epoch.clock_offset {
          Some(value) => Json(value)
          None => Json::null()
        },
        "satellites": Json(
          epoch.satellites.map(fn(satellite) {
            Json::object({
              "id": Json(satellite.id),
              "observations": Json(
                satellite.codes.mapi(fn(index, code) {
                  let value = satellite.observations[index]
                  Json::object({
                    "code": Json(code),
                    "value": match value.value {
                      Some(value) => Json(value)
                      None => Json::null()
                    },
                    "lli": match value.lli {
                      Some(value) => Json(value)
                      None => Json::null()
                    },
                    "ssi": match value.ssi {
                      Some(value) => Json(value)
                      None => Json::null()
                    },
                  })
                }),
              ),
            })
          }),
        ),
      })
    }),
  )
}
