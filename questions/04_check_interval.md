# Check interval

Ask:

> How often should I check on the running iteration? (In minutes. The pipeline runs as a detached subprocess — I'll poll its status file at this interval and either give you a status update or process the result.)
>
> Default: 2 minutes. Use a longer interval for slow pipelines (e.g. ML training jobs that take 30+ min per iteration); use a shorter one for fast pipelines.

Validate:

- Positive number (integer or float).
- Minimum 0.5 minutes (30 seconds). Below that, polling overhead dominates.

Store as `## Check Interval Minutes` in `tmp/answers.md`. No summarization.
