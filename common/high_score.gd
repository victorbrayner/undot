class_name HighScore
## Best score, kept on the device. In the browser it lives in the site's own storage.

static var path := "user://undot.cfg"


static func best() -> int:
	var file := ConfigFile.new()
	file.load(path)
	return file.get_value("score", "best", 0)


## Returns whether the score is a new record.
static func submit(score: int) -> bool:
	if score <= best():
		return false
	var file := ConfigFile.new()
	file.set_value("score", "best", score)
	file.save(path)
	return true
