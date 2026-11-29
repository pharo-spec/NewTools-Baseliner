"
I push the checked-out branch of my project, after its baseline was committed. See `BslReleaseStep`.

## Examples

```
BslPushStep instancePushingClap
```
"
Class {
	#name : 'BslPushStep',
	#superclass : 'BslReleaseStep',
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslPushStep class >> instancePushingClap [
	"Push the branch of Clap, after its baseline was committed"

	<sampleInstance>
	^ self project: BslReleaseNode instanceNeedingRelease
]

{ #category : 'printing' }
BslPushStep >> description [

	^ 'push'
]

{ #category : 'running' }
BslPushStep >> runWith: aReleaseRunner [

	aReleaseRunner access push: projectUrl
]
