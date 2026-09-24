// Calendar month-grid math for the dashboard clock calendar, fixed to Monday-first weeks and
// parameterized on a base date so today's highlight rolls over at midnight.

function checkLeapYear(year) {
    return (
        year % 400 == 0 ||
        (year % 4 == 0 && year % 100 != 0));
}

function getMonthDays(month, year) {
    const leapYear = checkLeapYear(year);
    if ((month <= 7 && month % 2 == 1) || (month >= 8 && month % 2 == 0)) return 31;
    if (month == 2 && leapYear) return 29;
    if (month == 2 && !leapYear) return 28;
    return 30;
}

function getNextMonthDays(month, year) {
    return getMonthDays(month == 12 ? 1 : month + 1, month == 12 ? year + 1 : year);
}

function getPrevMonthDays(month, year) {
    return getMonthDays(month == 1 ? 12 : month - 1, month == 1 ? year - 1 : year);
}

function getDateInXMonthsTime(x, baseDate) {
    if (!baseDate)
        baseDate = new Date();

    var targetMonth = baseDate.getMonth() + x;
    var targetYear = baseDate.getFullYear();

    targetYear += Math.floor(targetMonth / 12);
    targetMonth = (targetMonth % 12 + 12) % 12;

    return new Date(targetYear, targetMonth, 1);
}

function getCalendarLayout(dateObject, highlight, todayDate) {
    if (!dateObject) dateObject = new Date();
    if (!todayDate) todayDate = dateObject;
    const day = todayDate.getDate();
    const month = dateObject.getMonth() + 1;
    const year = dateObject.getFullYear();

    // JS days: 0 (Sun) to 6 (Sat) — weeks are Monday-first
    const firstDayJs = 1;

    // Calculate index of the first day of the month using midday for stability
    const firstOfMonth = new Date(year, month - 1, 1, 12, 0, 0);
    const firstOfMonthJsDay = firstOfMonth.getDay();
    const weekdayOfMonthFirst = (firstOfMonthJsDay - firstDayJs + 7) % 7;

    const daysInMonth = getMonthDays(month, year);
    const daysInNextMonth = getNextMonthDays(month, year);
    const daysInPrevMonth = getPrevMonthDays(month, year);

    // Fill
    var monthDiff = (weekdayOfMonthFirst == 0 ? 0 : -1);
    var toFill, dim;
    if (weekdayOfMonthFirst == 0) {
        toFill = 1;
        dim = daysInMonth;
    }
    else {
        toFill = (daysInPrevMonth - (weekdayOfMonthFirst - 1));
        dim = daysInPrevMonth;
    }
    var calendar = [...Array(6)].map(() => Array(7));
    var i = 0, j = 0;
    while (i < 6 && j < 7) {
        calendar[i][j] = {
            "day": toFill,
            "today": ((toFill == day && monthDiff == 0 && highlight) ? 1 : (
                monthDiff == 0 ? 0 : -1
            ))
        };
        toFill++;
        if (toFill > dim) {
            monthDiff++;
            if (monthDiff == 0)
                dim = daysInMonth;
            else if (monthDiff == 1)
                dim = daysInNextMonth;
            toFill = 1;
        }
        j++;
        if (j == 7) {
            j = 0;
            i++;
        }
    }
    return calendar;
}
