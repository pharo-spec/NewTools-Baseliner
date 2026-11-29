"
I test `BslIcebergRepositoryAccess` on real git repositories: each test creates repositories in a temporary directory, not registered in Iceberg (the access is given them with `repositories:`), with a bare repository as their remote, and deletes them afterwards. Commits change a file, not packages, so nothing is loaded in the image.

Push rights through GitHub are not tested: it needs the network and credentials.
"
Class {
	#name : 'BslIcebergRepositoryAccessTest',
	#superclass : 'TestCase',
	#instVars : [
		'directory',
		'repository',
		'access',
		'created'
	],
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> addRemote [
	"Give my repository a bare repository as its origin"

	created add: (IceRepositoryCreator new
		 location: directory / 'remote.git';
		 beBare;
		 createNewRepositoryNamed: 'remote').
	repository addRemote: (IceGitRemote name: 'origin' url: self remoteUrl)
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> clap [

	^ 'github://pharo-contributions/Clap'
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> cloneOfRemote [
	"Another clone of the origin of my repository, as somebody else's machine has"

	| clone |
	clone := IceRepositoryCreator new
		         remote: (IceGitRemote url: self remoteUrl);
		         location: directory / 'Elsewhere';
		         createRepository.
	created add: clone.
	self configureIdentityOf: clone.
	^ clone
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> commit: aMessage in: aRepository [
	"Commit a change of a file that holds aMessage, without any package"

	| file |
	file := aRepository location / 'notes.txt'.
	file ensureDelete.
	file writeStreamDo: [ :stream | stream nextPutAll: aMessage ].
	aRepository addFileToIndex: 'notes.txt'.
	^ aRepository commitIndexWithMessage: aMessage andParents: (aRepository head isUnbornBranch
		   ifTrue: [ #(  ) ]
		   ifFalse: [ { aRepository headCommit } ])
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> commitClapBaselineDeclaring: aString message: aMessage [
	"Commit BaselineOfClap in Tonel under src, its baseline: method declaring aString"

	self write: '{ #srcDirectory : ''src'' }' at: '.project' in: repository.
	self write: '{ #format : #tonel }' at: 'src/.properties' in: repository.
	self write: 'Package { #name : ''BaselineOfClap'' }' at: 'src/BaselineOfClap/package.st' in: repository.
	self
		write:
		(BslBaselineDocument tonelNamed: 'BaselineOfClap' withMethods: { (BslBaselineDocument baselineMethodDeclaring: aString) })
		at: 'src/BaselineOfClap/BaselineOfClap.class.st'
		in: repository.
	^ repository commitIndexWithMessage: aMessage andParents: { repository headCommit }
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> configureIdentityOf: aRepository [

	aRepository repositoryHandle config
		username: 'Baseliner Tests';
		email: 'baseliner@pharo.org'
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> newRepositoryNamed: aName [
	"A git repository of my directory, not registered in Iceberg, with its own identity to commit"

	| newRepository |
	newRepository := IceRepositoryCreator new
		                 location: directory / aName;
		                 subdirectory: 'src';
		                 createNewRepositoryNamed: aName.
	created add: newRepository.
	self configureIdentityOf: newRepository.
	^ newRepository
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> packagesOf: definitions [

	^ (BslBaselineDocument onDefinitions: definitions origin: BslOrigin new) currentVersion packages
		  collect: [ :each | each name ]
		  as: Array
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> push [

	repository branch pushTo: repository origin
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> remoteUrl [

	^ (directory / 'remote.git') resolve asZnUrl asString
]

{ #category : 'running' }
BslIcebergRepositoryAccessTest >> setUp [

	super setUp.
	directory := (FileReference newTempFilePrefix: 'baseliner-' suffix: '') ensureCreateDirectory.
	created := OrderedCollection new.
	repository := self newRepositoryNamed: 'Clap'.
	self commit: 'First' in: repository.
	repository headCommit createTag: 'v1.0.0'.
	self commit: 'Fix the parser' in: repository.
	self commit: 'Add an option' in: repository.
	access := BslIcebergRepositoryAccess new repositories: { repository }
]

{ #category : 'running' }
BslIcebergRepositoryAccessTest >> tearDown [

	created do: [ :each | each free ].
	directory ensureDeleteAll.
	super tearDown
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testBaselineAtTag [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	repository headCommit createTag: 'v1.1.0'.
	self commitClapBaselineDeclaring: 'spec package: ''Clap-Commands''' message: 'Add the commands'.
	self assert: (self packagesOf: (access baselineNamed: 'Clap' of: self clap at: 'v1.1.0')) equals: #( 'Clap-Core' )
]

{ #category : 'tests - errors' }
BslIcebergRepositoryAccessTest >> testBaselineAtUnknownTagRaisesNotFound [

	self should: [ access baselineNamed: 'Clap' of: self clap at: 'v9.0.0' ] raise: NotFound
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testBaselineCheckedOut [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	repository headCommit createTag: 'v1.1.0'.
	self commitClapBaselineDeclaring: 'spec package: ''Clap-Commands''' message: 'Add the commands'.
	self assert: (self packagesOf: (access baselineNamed: 'Clap' of: self clap)) equals: #( 'Clap-Commands' )
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testBaselineDocumentIsTheTonelFileOfTheClone [

	| document |
	self commitClapBaselineDeclaring: '' message: 'Add the baseline'.
	document := access baselineDocumentNamed: 'Clap' of: self clap.
	self assert: document origin file equals: repository location / 'src' / 'BaselineOfClap' / 'BaselineOfClap.class.st'
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testBaselineDocumentOfAProjectWithoutBaselineIsNil [

	self assert: (access baselineDocumentNamed: 'Clap' of: self clap) isNil
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testBaselineMissingAtTagIsNil [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	self assert: (access baselineNamed: 'Clap' of: self clap at: 'v1.0.0') isNil
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testBranchOf [

	self assert: (access branchOf: self clap) equals: 'master'
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testBranchOfDetachedHead [

	(repository tagNamed: 'v1.0.0') commit checkoutWithStrategy: IceCheckoutDoNotLoadPackages new.
	self assert: (access branchOf: self clap) isNil
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testCommitCommitsTheSavedBaseline [

	| document |
	self
		commitClapBaselineDeclaring:
		'spec baseline: ''Commander'' with: [ spec repository: ''github://pharo-contributions/Commander:v2.0.0/src'' ]'
		message: 'Add the baseline'.
	document := access baselineDocumentNamed: 'Clap' of: self clap.
	document apply: (BslSetProjectRepository project: 'Commander' repository: 'github://pharo-contributions/Commander:v2.0.1/src').
	document save.
	access commit: self clap baselineNamed: 'Clap' message: 'Pin Commander to v2.0.1'.
	self assert: (access commitsOf: self clap since: 'v1.0.0') first equals: 'Pin Commander to v2.0.1'.
	self assert:
		(((access baselineNamed: 'Clap' of: self clap) detect: [ :each | each isMethodDefinition ]) source includesSubstring:
			 'Commander:v2.0.1')
]

{ #category : 'tests - writing errors' }
BslIcebergRepositoryAccessTest >> testCommitWithoutBaselineRaisesError [

	self should: [ access commit: self clap baselineNamed: 'Clap' message: 'Pin' ] raise: Error
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testCommitsSince [

	self assert: (access commitsOf: self clap since: 'v1.0.0') asArray equals: #( 'Add an option' 'Fix the parser' )
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testCommitsSinceAnswersSubjectLines [

	self
		commit: 'Add a command

The command lists the options.'
		in: repository.
	self assert: (access commitsOf: self clap since: 'v1.0.0') first equals: 'Add a command'
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testCommitsSinceTagOfHead [

	repository headCommit createTag: 'v1.1.0'.
	self assert: (access commitsOf: self clap since: 'v1.1.0') isEmpty
]

{ #category : 'tests - errors' }
BslIcebergRepositoryAccessTest >> testCommitsSinceUnknownTagRaisesNotFound [

	self should: [ access commitsOf: self clap since: 'v9.0.0' ] raise: NotFound
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testHasNoUnpushedCommitsOncePushed [

	self addRemote.
	self push.
	self deny: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testHasUnpushedCommitsAfterLocalCommit [

	self addRemote.
	self push.
	self commit: 'Not pushed yet' in: repository.
	self assert: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testHasUnpushedCommitsWithoutRemoteBranch [

	self addRemote.
	self assert: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testIsBehindOnceFetched [

	| elsewhere |
	self addRemote.
	self push.
	elsewhere := self cloneOfRemote.
	self commit: 'Pushed from elsewhere' in: elsewhere.
	elsewhere branch pushTo: elsewhere origin.
	self deny: (access isBehind: self clap).
	access fetch: self clap.
	self assert: (access isBehind: self clap).
	self deny: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testIsCloned [

	self assert: (access isCloned: self clap).
	self deny: (access isCloned: 'github://pharo-contributions/Unknown')
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testLatestVersionTagKnowsItsCommit [

	| tagged |
	tagged := repository headCommit.
	tagged createTag: 'v1.1.0'.
	self assert: (access latestVersionTagOf: self clap) commit equals: tagged
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testLatestVersionTagOf [

	repository headCommit createTag: 'v1.1.0'.
	self assert: (access latestVersionTagOf: self clap) name equals: 'v1.1.0'
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testProjectUrlOfBaselineInNoRepositoryIsNil [

	self assert: (access projectUrlOfBaseline: 'BaselineOfClap') isNil
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testProjectUrlOfBaselineOnAnotherHost [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	repository addRemote: (IceGitRemote name: 'origin' url: 'https://git.example.org/pharo-contributions/Clap.git').
	self assert: (access projectUrlOfBaseline: 'BaselineOfClap') equals: 'https://git.example.org/pharo-contributions/Clap.git'
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testProjectUrlOfBaselineOnGitHub [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	repository addRemote: (IceGitRemote name: 'origin' url: 'git@github.com:pharo-contributions/Clap.git').
	self assert: (access projectUrlOfBaseline: 'BaselineOfClap') equals: self clap
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testProjectUrlOfBaselineWithoutOriginIsNil [

	self commitClapBaselineDeclaring: 'spec package: ''Clap-Core''' message: 'Add the baseline'.
	self assert: (access projectUrlOfBaseline: 'BaselineOfClap') isNil
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testPushPushesTheBranch [

	self addRemote.
	self push.
	self commit: 'Fix the help' in: repository.
	access push: self clap.
	self deny: (access hasUnpushedCommits: self clap)
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testPushRightsOutsideGitHubAreUnknown [

	self assert: (access pushRightsOf: 'gitlab://pharo-contributions/Clap') equals: #unknown
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testPushTagPushesTheTag [

	self addRemote.
	self push.
	access tag: self clap as: 'v1.1.0'.
	access pushTag: 'v1.1.0' of: self clap.
	self assert: ((self cloneOfRemote tags collect: [ :each | each name ]) includes: 'v1.1.0')
]

{ #category : 'tests - tags' }
BslIcebergRepositoryAccessTest >> testRecentTagNamesAreAtMostTheCountAsked [

	repository headCommit createTag: 'release-3'.
	repository headCommit createTag: 'v1.1.0'.
	self assert: (access recentTagNamesOf: self clap count: 2) size equals: 2
]

{ #category : 'tests - tags' }
BslIcebergRepositoryAccessTest >> testRecentTagNamesOfACommitPutItsVersionTagsFirst [
	"The tags of the head, the most recent commit, come first: its version tags, highest first, then the others"

	repository headCommit createTag: 'release-3'.
	repository headCommit createTag: 'v1.10.0'.
	repository headCommit createTag: 'v1.9.0'.
	self assert: ((access recentTagNamesOf: self clap count: 5) first: 2) equals: #( 'v1.10.0' 'v1.9.0' )
]

{ #category : 'tests - writing' }
BslIcebergRepositoryAccessTest >> testTagTagsTheHead [

	access tag: self clap as: 'v1.1.0'.
	self assert: (access latestVersionTagOf: self clap) name equals: 'v1.1.0'.
	self assert: (access commitsOf: self clap since: 'v1.1.0') isEmpty
]

{ #category : 'tests - writing errors' }
BslIcebergRepositoryAccessTest >> testTagThatExistsRaisesError [

	self should: [ access tag: self clap as: 'v1.0.0' ] raise: Error
]

{ #category : 'tests' }
BslIcebergRepositoryAccessTest >> testTagsOf [

	repository headCommit createTag: 'release-3'.
	self assert: ((access tagsOf: self clap) collect: [ :each | each name ] as: Set) equals: #( 'v1.0.0' 'release-3' ) asSet
]

{ #category : 'tests - errors' }
BslIcebergRepositoryAccessTest >> testTagsOfNotClonedRaisesNotFound [

	self should: [ access tagsOf: 'github://pharo-contributions/Unknown' ] raise: NotFound
]

{ #category : 'helpers' }
BslIcebergRepositoryAccessTest >> write: aString at: aPath in: aRepository [
	"Write the file aPath, relative to the working tree of aRepository, and add it to the index"

	| file |
	file := aRepository location resolveString: aPath.
	self assert: (file fullName beginsWith: aRepository location fullName).
	file parent ensureCreateDirectory.
	file ensureDelete.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	aRepository addFileToIndex: aPath
]
