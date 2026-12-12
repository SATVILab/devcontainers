options(renv.config.autoloader.enabled=FALSE)
args <- commandArgs(TRUE)
lock <- renv::lockfile_read(args[1])
project <- tempfile()
dir.create(project)
lib <- file.path(project,"library")
dir.create(lib)
Sys.setenv(RENV_PATHS_ROOT=file.path(project,"renv"),RENV_PATHS_CACHE=args[2],RENV_CONFIG_CONSENT="TRUE")
file.copy(args[1],file.path(project,"renv.lock"))
setwd(project)
trace(".policy_origin", where=asNamespace("renvvv"), exit=quote({
 if (record$Package %in% c("tidyselect","MASS") && !isTRUE(returnValue())) {
 print(repository); print(desc[grepl("^(Built|Package|Version|Remote.*|Repository|NeedsCompilation)$",names(desc))])
 }
}))
pkgs <- c("MASS","tidyselect","cli","glue","lifecycle","rlang","vctrs","withr","lattice")
res <- renvvv::renvvv_restore(binary_policy="exact",backend="native",details=TRUE,skip=setdiff(names(lock$Packages),pkgs),args_restore=list(project=project,library=lib))
for(p in c("MASS","tidyselect")){
  files <- list.files(args[2],"^DESCRIPTION$",recursive=TRUE,full.names=TRUE)
  for (f in files[basename(dirname(files))==p]) {
    print(f)
    print(list.files(dirname(f)))
    a <- read.dcf(f)[1,];print(a[grepl("^(Built|Package|Version|Remote.*|Repository|NeedsCompilation)$",names(a))])
  }
}
