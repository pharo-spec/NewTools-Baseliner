"
I am the repository access of the image: I answer from the clones Iceberg knows, and ask GitHub for push rights through `IceGitHubAPI`, with the credentials of Iceberg. See `BslRepositoryAccess`.

## Examples

```
BslIcebergRepositoryAccess exampleNewToolsBaseliner
```

## Design Rationale

- I find the clone of a project URL as Metacello's integration of Iceberg does (`IceProviderRepositoryType>>guessRegisteredRepository`): the valid repository named as the project. A clone found by Metacello is the one I answer about, and `clone:` goes through the same integration (`IceMetacelloRepositoryType>>mcRepository`), so the clone is made and registered as Metacello makes it.
- `repositories:` replaces Iceberg's registry by other repositories, so that I can answer about repositories that are not registered, without changing the registry.
- A release writes the baseline in its Tonel file, in the working tree of the clone, and commits that file alone, with libgit (`IceRepository>>commitIndexWithMessage:andParents:`), not through the working copy of the image: it works the same whether the baseline is loaded in the image or not, and commits nothing else. When the image works on the head, its working copy then moves to the new commit and a baseline loaded is loaded again from it, so that Iceberg shows nothing to commit.
- `pushTag:of:` pushes the one tag: pushing a branch with Iceberg pushes every local tag.
- Changes not committed are those of the code loaded in the image (`IceRepository>>isModified`): it is what a commit made from the image would contain.

## Usage

Created with `new`, answering about the registry of Iceberg. Project URLs of hosting services only (`github://`, `gitlab://`, `bitbucket://`, `git://`): a `gitlocal://` URL names no project.

## Implementation Notes

- A detached head has neither unpushed commits nor is behind: it has no branch to compare with its remote.
- `pushRightsOf:` answers `#unknown` when Iceberg has no GitHub credentials (GitHub tells the permissions only to an authenticated user), when GitHub refuses them, and when the request fails. `IceGitHubAPI` opens a login window when GitHub refuses its credentials (`handleUnauthorized:`), so I first ask GitHub for the user, once, without that handling (`gitHubAcceptsCredentials`), and ask for push rights only with credentials it accepts: building a release tree never opens a window.
- `projectUrlOfBaseline:` looks in the checked-out commit of each clone, not in its working copy, which lists only the packages loaded in the image; it names the project from the origin remote (`git@github.com:owner/name.git` is `github://owner/name`).
"
Class {
	#name : 'BslIcebergRepositoryAccess',
	#superclass : 'BslRepositoryAccess',
	#instVars : [
		'repositories',
		'gitHub',
		'credentialsAccepted'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'examples' }
BslIcebergRepositoryAccess class >> exampleNewToolsBaseliner [
	"What a release asks about the clone of the Baseliner in this image, answered by Iceberg. Push rights are left out: asking GitHub may open a login window"

	<example>
	| access url latest facts |
	access := self new.
	url := 'github://pharo-spec/NewTools-Baseliner'.
	latest := access latestVersionTagOf: url.
	facts := OrderedDictionary new.
	facts
		at: #branch put: (access branchOf: url);
		at: #latestVersionTag put: latest.
	latest ifNotNil: [ facts at: #commitsSinceLatestVersionTag put: (access commitsOf: url since: latest name) ].
	facts
		at: #hasUncommittedChanges put: (access hasUncommittedChanges: url);
		at: #hasUnpushedCommits put: (access hasUnpushedCommits: url);
		at: #isBehind put: (access isBehind: url).
	^ facts inspect
]

{ #category : 'writing' }
BslIcebergRepositoryAccess >> baselineDocumentNamed: aProjectName of: aProjectUrl [
	"The Tonel file of the baseline in the working tree of the clone, saved there and committed from there (commit:baselineNamed:message:), whether the baseline is loaded in the image or not"

	| file |
	file := self baselineFileNamed: aProjectName in: (self repositoryAt: aProjectUrl).
	file exists ifFalse: [ ^ nil ].
	^ BslBaselineDocument onTonelFile: file
]

{ #category : 'private - writing' }
BslIcebergRepositoryAccess >> baselineFileNamed: aProjectName in: anIceRepository [

	| className |
	className := 'BaselineOf' , aProjectName.
	^ (anIceRepository location resolvePath: anIceRepository subdirectoryPath) / className / (className , '.class.st')
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> baselineNamed: aProjectName in: aRepository at: aCommit [
	"Read from aCommit as IceMetacelloRepositoryAdapter>>baselineOf:atVersion: reads it: nothing is checked out nor loaded"

	| name |
	name := 'BaselineOf' , aProjectName.
	(aCommit includesPackageNamed: name) ifFalse: [ ^ nil ].
	^ (aRepository mcVersionFor:
		   (IceSavedPackageVersion fromCommit: aCommit package: (IcePackage named: name repository: aRepository) mcPackage)) snapshot
		  definitions
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> baselineNamed: aProjectName of: aProjectUrl [

	| repository |
	repository := self repositoryAt: aProjectUrl.
	^ self baselineNamed: aProjectName in: repository at: repository headCommit
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> baselineNamed: aProjectName of: aProjectUrl at: aTagName [

	| repository |
	repository := self repositoryAt: aProjectUrl.
	^ self baselineNamed: aProjectName in: repository at: (self tagNamed: aTagName in: repository of: aProjectUrl) commit
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> branchOf: aProjectUrl [

	| head |
	head := (self repositoryAt: aProjectUrl) head.
	head isBranch ifFalse: [ ^ nil ].
	^ head name
]

{ #category : 'operations' }
BslIcebergRepositoryAccess >> clone: aProjectUrl [
	"Through Metacello's integration of Iceberg, which clones the default branch and registers the clone in Iceberg"

	(self isCloned: aProjectUrl) ifTrue: [ ^ self ].
	(IceMetacelloRepositoryType for: aProjectUrl) mcRepository
]

{ #category : 'writing' }
BslIcebergRepositoryAccess >> commit: aProjectUrl baselineNamed: aProjectName message: aString [
	"Commit the Tonel file of the baseline as it is on disk, alone. When the image works on the head, its working copy moves to the new commit, and a baseline loaded is loaded again from it, so that Iceberg shows nothing to commit"

	| iceRepository file previousHead newCommit |
	iceRepository := self repositoryAt: aProjectUrl.
	file := self baselineFileNamed: aProjectName in: iceRepository.
	file exists ifFalse: [ self error: ('{1} is not found' format: { file fullName }) ].
	iceRepository head validateIsBranch.
	previousHead := iceRepository headCommit.
	iceRepository addFileToIndex: (file relativeTo: iceRepository location) pathString.
	newCommit := iceRepository commitIndexWithMessage: aString andParents: { previousHead }.
	self
		workingCopyOf: iceRepository
		moves: previousHead
		to: newCommit
		reloading: 'BaselineOf' , aProjectName
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> commitsOf: aProjectUrl since: aTagName [

	| repository tag walk |
	repository := self repositoryAt: aProjectUrl.
	tag := self tagNamed: aTagName in: repository of: aProjectUrl.
	walk := repository newCommitWalk.
	^ [
		  walk
			  fromCommit: repository headCommit;
			  uptoCommit: tag commit.
		  walk commits collect: [ :each | self subjectOf: each comment ] ] ensure: [ walk close ]
]

{ #category : 'operations' }
BslIcebergRepositoryAccess >> fetch: aProjectUrl [

	(self repositoryAt: aProjectUrl) fetch
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> gitHub [

	^ gitHub ifNil: [ gitHub := IceGitHubAPI new ]
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> gitHubAcceptsCredentials [
	"Whether Iceberg has GitHub credentials and GitHub accepts them; asked once. IceGitHubAPI opens a login window when GitHub refuses its credentials (handleUnauthorized:): asking for the user first, without that handling, keeps a release from opening it"

	^ credentialsAccepted ifNil: [
		  credentialsAccepted := self gitHub credentials isNotNil and: [
			                         [ self gitHubAnswers: 'user' ]
				                         on: Error
				                         do: [ false ] ] ]
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> gitHubAnswers: aPath [
	"Whether GitHub answers the GET of aPath with a success, with the credentials of Iceberg, without asking for others when it refuses them"

	| client response |
	client := self gitHub newRequestTo: aPath.
	response := [
		            client
			            get;
			            response ] ensure: [ client close ].
	^ response isSuccess
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> gitHubPrefix [

	^ 'github://'
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> hasUncommittedChanges: aProjectUrl [

	^ (self repositoryAt: aProjectUrl) isModified
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> hasUnpushedCommits: aProjectUrl [

	| head |
	head := (self repositoryAt: aProjectUrl) head.
	head isBranch ifFalse: [ ^ false ].
	^ head hasUpstream not or: [ head outgoingCommits isNotEmpty ]
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> isBehind: aProjectUrl [

	| head |
	head := (self repositoryAt: aProjectUrl) head.
	^ head isBranch and: [ head hasUpstream and: [ head incomingCommits isNotEmpty ] ]
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> isCloned: aProjectUrl [

	^ (self repositoryAt: aProjectUrl ifAbsent: [ nil ]) isNotNil
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> projectUrlOfBaseline: aBaselineClassName [
	"Named from the origin remote of the clone whose checked-out commit has the package aBaselineClassName, as a baseline names it: github://owner/name for git@github.com:owner/name.git"

	| repository remote |
	repository := self repositories
		              detect: [ :each | each isValid and: [ each headCommit includesPackageNamed: aBaselineClassName ] ]
		              ifNone: [ ^ nil ].
	remote := repository remoteNamed: 'origin' ifAbsent: [ ^ nil ].
	^ (self schemeOfHost: remote host) ifNil: [ remote url ] ifNotNil: [ :scheme |
		  '{1}://{2}/{3}' format: {
			  scheme.
			  remote owner.
			  remote projectName } ]
]

{ #category : 'writing' }
BslIcebergRepositoryAccess >> push: aProjectUrl [

	| iceRepository |
	iceRepository := self repositoryAt: aProjectUrl.
	iceRepository branch pushTo: iceRepository origin
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> pushRightsOf: aProjectUrl [
	"Asked to GitHub with the credentials of Iceberg. Unknown for the other hosts, without credentials or with credentials GitHub refuses, or when GitHub does not answer"

	| path |
	(aProjectUrl beginsWith: self gitHubPrefix) ifFalse: [ ^ #unknown ].
	self gitHubAcceptsCredentials ifFalse: [ ^ #unknown ].
	path := (aProjectUrl allButFirst: self gitHubPrefix size) substrings: '/'.
	^ [
		  (self gitHub canPushTo: path first project: path second)
			  ifTrue: [ #granted ]
			  ifFalse: [ #denied ] ]
		  on: Error
		  do: [ #unknown ]
]

{ #category : 'writing' }
BslIcebergRepositoryAccess >> pushTag: aTagName of: aProjectUrl [
	"Push only the tag aTagName: pushing the branch pushes every tag"

	| iceRepository remote |
	iceRepository := self repositoryAt: aProjectUrl.
	remote := iceRepository origin.
	iceRepository handleLibgitError: [
		iceRepository branch
			pushTag: (IceTag named: aTagName inRepository: iceRepository)
			toRemote: remote
			gitRemote: (LGitRemote of: iceRepository repositoryHandle named: remote name) lookup
			progress: IcePushTransferProgress new ]
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> recencyOfTag: aTag in: aProjectUrl [
	"The date of its commit"

	^ aTag commit datetime
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> repositories [
	"The Iceberg repositories I look clones up in: Iceberg's registry unless I was given others"

	^ repositories ifNil: [ IceRepository registry ]
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> repositories: aCollection [

	repositories := aCollection
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> repositoryAt: aProjectUrl [

	^ self repositoryAt: aProjectUrl ifAbsent: [ self repositoryNotFound: aProjectUrl ]
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> repositoryAt: aProjectUrl ifAbsent: aBlock [
	"The clone of aProjectUrl, found as Metacello's integration of Iceberg finds it: a valid repository named as the project"

	| name |
	name := (IceMetacelloRepositoryType for: aProjectUrl) projectName.
	^ self repositories detect: [ :each | each name = name and: [ each isValid ] ] ifNone: aBlock
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> schemeOfHost: aHostName [
	"The scheme Metacello names the repositories of aHostName with, nil for another host"

	^ {
		  ('github.com' -> 'github').
		  ('gitlab.com' -> 'gitlab').
		  ('bitbucket.org' -> 'bitbucket') } asDictionary at: aHostName ifAbsent: [ nil ]
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> subjectOf: aCommitMessage [

	^ aCommitMessage lines ifEmpty: [ '' ] ifNotEmpty: [ :lines | lines first ]
]

{ #category : 'writing' }
BslIcebergRepositoryAccess >> tag: aProjectUrl as: aTagName [

	(self repositoryAt: aProjectUrl) headCommit createTag: aTagName
]

{ #category : 'private' }
BslIcebergRepositoryAccess >> tagNamed: aTagName in: aRepository of: aProjectUrl [

	^ aRepository tags detect: [ :each | each name = aTagName ] ifNone: [ NotFound signalFor: aTagName in: aProjectUrl ]
]

{ #category : 'accessing' }
BslIcebergRepositoryAccess >> tagsOf: aProjectUrl [

	^ (self repositoryAt: aProjectUrl) tags
]

{ #category : 'private - writing' }
BslIcebergRepositoryAccess >> workingCopyOf: anIceRepository moves: aCommit to: aNewCommit reloading: aPackageName [

	| workingCopy |
	workingCopy := anIceRepository workingCopy.
	workingCopy referenceCommit = aCommit ifFalse: [ ^ self ].
	workingCopy adoptCommit: aNewCommit.
	((workingCopy includesPackageNamed: aPackageName) and: [ (workingCopy packageNamed: aPackageName) isLoaded ]) ifTrue: [
		workingCopy loadPackageNamed: aPackageName fromCommit: aNewCommit ]
]
