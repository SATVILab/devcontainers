args <- commandArgs(TRUE)
lock <- normalizePath(args[1])
mode <- args[2]
root <- tempfile()
dir.create(root)
setwd(root)
lib <- file.path(root,"library")
dir.create(lib)
Sys.setenv(RENV_PATHS_ROOT=file.path(root,"renv"), RENV_CONFIG_AUTOLOADER_ENABLED="FALSE", RENV_CONFIG_CONSENT="TRUE", RENVVV_PROVIDER_PROFILE="none")
locked <- renv::lockfile_read(lock)
p <- if (Sys.getenv("BIOC")=="3.20") "foreign" else "MASS"
target <- locked$Packages[[p]]
file.copy(lock,"renv.lock")
cat("diagnostic",mode,p,target$Version,"R",as.character(getRversion()),"renv",as.character(packageVersion("renv")),"\n")
repos <- c(CRAN="https://cloud.r-project.org")
options(repos=repos,pkgType="source",renv.config.install.shortcuts=FALSE)
tryCatch({
  if(mode=="staged"){
if (p=="MASS") options(renvvv.providers = function() {
    repos <- unlist(locked$R$Repositories)
    url <- "https://packagemanager.posit.co/cran/__linux__/jammy/2023-01-01"
    found <- renvvv::renvvv_providers(c(repos, snapshot=url), "3.16", profile="none")
    i <- which(found$providers$url == url & found$providers$selected)
    print(found$providers)
    if (length(i)) {
      name <- found$providers$name[i]
      db <- found$indexes[[name]]
      found$indexes[[name]] <- db[which(db[, "Package"]==p & db[,"Version"]==target$Version),,drop=FALSE]
      found$providers$origin[i] <- repos[["CRAN"]]
      print(found$indexes[[name]][,intersect(c("Package","Version","Built","Repository"),colnames(db)),drop=FALSE])
    }
    found
  })
    r <- renvvv::renvvv_restore(backend="native",binary_policy="exact",details=TRUE,skip=setdiff(names(locked$Packages),p),args_restore=list(project=root,library=lib))
    x <- Filter(function(r) r$package==p,r$packages)[[1]]
    print(x[c("acquisition","actual_version","lockfile_match")])
    stopifnot(x$actual_version==target$Version,x$usability$loadability=="loadable")
  } else {
    if(mode=="planned"){
      dir.create("downloads")
      locked$Packages <- locked$Packages[p]
      plan <- renvvv:::.policy_plan(locked, lib,"exact", TRUE, character(), normalizePath("downloads"))
      print(plan$acquisition)
      locked$Packages <- plan$records
      print(locked$Packages[[p]][c("Source","Path","Repository")])
      repos <- plan$repositories
      locked$R$Repositories <- as.list(repos)
    }
    renv::restore(project=root,library=lib,lockfile=locked,packages=p,repos=repos,prompt=FALSE,strict=TRUE,retry=FALSE,transactional=FALSE,rebuild=mode=="forced")
  }
},error=function(e) stop("diagnostic error ",conditionMessage(e)))
stopifnot(identical(unname(tools::md5sum(lock)),unname(tools::md5sum("renv.lock"))))
.libPaths(lib,include.site=FALSE)
for (path in .libPaths()){
  d <- file.path(path,p,"DESCRIPTION")
  cat("diagnostic",mode,p,d,if(file.exists(d)) paste(read.dcf(d,fields=c("Version","Priority","Repository","Built")),collapse=" ") else "missing","\n")
}
stopifnot(file.exists(file.path(lib,p,"DESCRIPTION")))
ns <- loadNamespace(p,lib.loc=.libPaths())
cat("resolved",mode,p,getNamespaceInfo(ns,"path"),as.character(getNamespaceVersion(ns)),"\n")
stopifnot(identical(as.character(getNamespaceVersion(ns)),target$Version))
if (p=="foreign") {
  foreign::write.dbf(data.frame(n=1:3),"x.dbf")
  stopifnot(all(foreign::read.dbf("x.dbf")$n==1:3))
} else stopifnot(as.numeric(MASS::fractions(1/3))==1/3)
cat("verified",mode,p,target$Version,"\n")

