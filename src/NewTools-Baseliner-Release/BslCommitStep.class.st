"
I commit the baseline of my project, with my message (""Pin Clap to v1.0.1""). See `BslReleaseStep`.

## Examples

```
BslCommitStep instancePinningCommander
```
"
Class {
	#name : 'BslCommitStep',
	#superclass : 'BslReleaseStep',
	#instVars : [
		'message'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslCommitStep class >> instancePinningCommander [
	"Commit the baseline of Clap, which pins Commander to its new tag"

	<sampleInstance>
	^ self project: BslReleaseNode instanceNeedingRelease message: 'Pin Commander to v2.0.1'
]

{ #category : 'instance creation' }
BslCommitStep class >> project: aNode message: aString [

	^ (self project: aNode)
		  setMessage: aString;
		  yourself
]

{ #category : 'printing' }
BslCommitStep >> description [

	^ 'commit "{1}"' format: { message }
]

{ #category : 'accessing' }
BslCommitStep >> message [

	^ message
]

{ #category : 'running' }
BslCommitStep >> runWith: aReleaseRunner [

	aReleaseRunner access commit: projectUrl baselineNamed: projectName message: message
]

{ #category : 'initialization' }
BslCommitStep >> setMessage: aString [

	message := aString
]
