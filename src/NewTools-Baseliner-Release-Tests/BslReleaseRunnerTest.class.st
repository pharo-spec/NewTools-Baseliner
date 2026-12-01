"
I test `BslReleaseRunner` on trees read from a recorded access: the steps made in order, the baselines pinned again, the tags made, a run stopped by a failure, and the report of a run.
"
Class {
	#name : 'BslReleaseRunnerTest',
	#superclass : 'BslReleaseTestCase',
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'helpers' }
BslReleaseRunnerTest >> baselineSourceOf: aProjectName [
	"The source of baseline: at the head of aProjectName, as the run left it"

	^ ((access baselineNamed: aProjectName of: (self urlOf: aProjectName)) detect: [ :each |
		   each isMethodDefinition and: [ each selector = #baseline: ] ]) source
]

{ #category : 'tests - failures' }
BslReleaseRunnerTest >> testAFailedRunTellsTheStepAndWhy [

	| runner |
	self clapOnCommander.
	self release: 'Commander'.
	self release: 'Clap'.
	access repository: (self urlOf: 'Clap') failOn: #push.
	runner := tree runner run.
	self deny: runner isSuccess.
	self assert: runner failure key text equals: 'Clap: push'.
	self assert: runner failure value equals: 'push of github://pharo-contributions/Clap failed (recorded)'
]

{ #category : 'tests - failures' }
BslReleaseRunnerTest >> testAFailedRunTellsWhatIsDoneAndWhatRemains [

	| runner |
	self clapOnCommander.
	self release: 'Commander'.
	self release: 'Clap'.
	access repository: (self urlOf: 'Clap') failOn: #push.
	runner := tree runner run.
	self
		assert: (runner done collect: [ :each | each text ] as: Array)
		equals:
		#( 'Commander: create version v2.0.1' 'Commander: push version v2.0.1' 'Clap: pin Commander to v2.0.1' 'Clap: commit "Pin Commander to v2.0.1"' ).
	self assert: runner remaining size equals: 5
]

{ #category : 'tests' }
BslReleaseRunnerTest >> testASuccessfulRunMakesEveryStep [

	| runner |
	self clapOnCommander.
	self release: 'Clap'.
	runner := tree runner run.
	self assert: runner isSuccess.
	self assert: runner failure isNil.
	self assert: runner done size equals: 4.
	self assert: runner remaining isEmpty
]

{ #category : 'tests' }
BslReleaseRunnerTest >> testRunKeepsThePinsNotReleased [

	self clapOnCommander.
	self release: 'Commander'.
	tree runner run.
	self assert: ((self baselineSourceOf: 'Clap') includesSubstring: (self pin: 'Commander' at: 'v2.0.0'))
]

{ #category : 'tests' }
BslReleaseRunnerTest >> testRunMakesTheStepsInOrder [

	self clapOnCommander.
	self release: 'Commander'.
	self release: 'Clap'.
	tree runner run.
	self
		assert: access actions asArray
		equals:
			#( 'tag Commander v2.0.1' 'push the tag v2.0.1 of Commander' 'save BaselineOfClap of Clap' 'commit Clap "Pin Commander to v2.0.1"'
			   'push Clap' 'tag Clap v1.0.1' 'push the tag v1.0.1 of Clap' 'save BaselineOfRoot of Root' 'commit Root "Pin Clap to v1.0.1"' )
]

{ #category : 'tests' }
BslReleaseRunnerTest >> testRunPinsTheNewTags [

	self clapOnCommander.
	self release: 'Clap'.
	tree runner run.
	self assert: ((self baselineSourceOf: 'Root') includesSubstring: (self pin: 'Clap' at: 'v1.0.1'))
]

{ #category : 'tests - failures' }
BslReleaseRunnerTest >> testRunStopsAtTheFirstFailure [

	self clapOnCommander.
	self release: 'Commander'.
	self release: 'Clap'.
	access repository: (self urlOf: 'Clap') failOn: #push.
	tree runner run.
	self assert: access actions last equals: 'commit Clap "Pin Commander to v2.0.1"'
]

{ #category : 'tests' }
BslReleaseRunnerTest >> testRunTagsTheProjectsReleased [

	self clapOnCommander.
	self release: 'Clap'.
	tree runner run.
	self assert: (access currentVersionTagOf: (self urlOf: 'Clap')) name equals: 'v1.0.1'
]

{ #category : 'tests - printing' }
BslReleaseRunnerTest >> testTextOfAFailedRun [

	self clapOnCommander.
	self release: 'Clap'.
	access repository: (self urlOf: 'Clap') failOn: #pushTag.
	self assert: tree runner run text equals: 'Done
  1. Clap: create version v1.0.1

Failed
  2. Clap: push version v1.0.1
     pushTag of github://pharo-contributions/Clap failed (recorded)

Not done
  3. Root: pin Clap to v1.0.1
  4. Root: commit "Pin Clap to v1.0.1"'
]

{ #category : 'tests - printing' }
BslReleaseRunnerTest >> testTextOfASuccessfulRun [

	self clapOnCommander.
	self release: 'Clap'.
	self assert: tree runner run text equals: 'Done
  1. Clap: create version v1.0.1
  2. Clap: push version v1.0.1
  3. Root: pin Clap to v1.0.1
  4. Root: commit "Pin Clap to v1.0.1"'
]
