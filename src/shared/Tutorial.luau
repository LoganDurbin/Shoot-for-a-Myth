--!strict
-- The first-time guide: one step at a time, worked out on the server from
-- saved stats (TutorialService puts it on the player attribute TutorialStep;
-- 0 when done). Steps never go backwards: each is judged from the last.

export type Step = {
	Title: string,
	Hint: string,
	Target: "Court" | "Plot" | "CollectPad" | nil, -- where the guide beam points
}

local Tutorial = {}

local Steps: { Step } = {
	{
		Title = "Head to the court",
		Hint = "Follow the beam to the basketball pad to start shooting.",
		Target = "Court",
	},
	{
		Title = "Make a shot",
		Hint = "Hold to fill the meter and let go in the green.",
		Target = nil,
	},
	{
		Title = "Cash out",
		Hint = "After a make, Cash Out to roll a beast, or Step Back for better odds.",
		Target = nil,
	},
	{
		Title = "Place your beast",
		Hint = "Go to your locker room and press an empty spot to place it.",
		Target = "Plot",
	},
	{
		Title = "Collect your income",
		Hint = "Your beasts earn cash. Step on the collect pad to bank it.",
		Target = "CollectPad",
	},
}
Tutorial.Steps = Steps

export type Progress = {
	SeriesStarted: number,
	Makes: number,
	CashOuts: number,
	HasPlaced: boolean,
	Collects: number,
}

-- The current step (1..#Steps), or 0 when the guide is finished.
function Tutorial.StepFor(progress: Progress): number
	if progress.Collects > 0 then
		return 0
	elseif progress.HasPlaced then
		return 5
	elseif progress.CashOuts > 0 then
		return 4
	elseif progress.Makes > 0 then
		return 3
	elseif progress.SeriesStarted > 0 then
		return 2
	end
	return 1
end

return Tutorial
