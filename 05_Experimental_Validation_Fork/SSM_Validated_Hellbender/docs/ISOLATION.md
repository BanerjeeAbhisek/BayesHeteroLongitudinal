# Isolation from the recovered project

This project was created beside, not inside, the recovered pipeline. It has:

- a distinct root directory (`SSM_Validated_Hellbender`);
- distinct SLURM job names prefixed `ssmv2_`;
- a distinct R library (`~/data/R/ssmv2-library`);
- a distinct results root (`results/validation_v2`);
- separate manifests, logs, configuration and CmdStan executables;
- no code path that sources `Recovered_code`.

The controlled `analysis_data.rds` file was copied byte-for-byte so the original
remains untouched. The source-project tree hash recorded before construction was:

```text
68c4ed1cd5c1dcd9d06ab009b3171f8fb5d7e92db75cd8704833505bdb44d9e4
```

This hash covers the writable recovered copy, excluding `.Rproj.user`.
