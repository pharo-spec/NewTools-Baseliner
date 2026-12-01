"
I am one step of a `BslReleasePlan`: a change of the repository of one project (its name and project URL), described in the words of the plan (`description`, `text`).

My subclasses are the kinds of step, in the order a released project goes through them:
- `BslPinStep`: pin the dependencies released to their new tags in its baseline;
- `BslCommitStep`: commit that baseline;
- `BslPushStep`: push its branch;
- `BslTagStep`: tag its checked-out commit;
- `BslPushTagStep`: push that tag.

## Examples

```
BslReleaseStep exampleSteps
```

## Design Rationale

- One class per kind of step, so that running a step is sent to the step (step 6 of the release plan), and each holds only what it needs.

## Usage

Created by `BslReleasePlan` from the nodes of a `BslReleaseTree` (`project:` and the creation methods of my subclasses), and immutable afterwards. `BslReleaseRunner>>run` sends `runWith:` to each step, which makes its change through the access of the runner.
"
Class {
	#name : 'BslReleaseStep',
	#superclass : 'Object',
	#instVars : [
		'projectName',
		'projectUrl'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'examples' }
BslReleaseStep class >> exampleSteps [
	"The steps of a plan, each with its text"

	<example>
	^ (BslReleasePlan instanceRecorded steps collect: [ :each | each class name -> each text ]) inspect
]

{ #category : 'instance creation' }
BslReleaseStep class >> project: aNode [
	"A step changing the repository of aNode, a BslReleaseNode"

	^ self new
		  setProject: aNode;
		  yourself
]

{ #category : 'printing' }
BslReleaseStep >> description [
	"What I do, in the words of the release plan, starting lowercase: 'create version v1.0.1'"

	^ self subclassResponsibility
]

{ #category : 'testing' }
BslReleaseStep >> isPin [

	^ false
]

{ #category : 'printing' }
BslReleaseStep >> printOn: aStream [

	aStream nextPutAll: self text
]

{ #category : 'accessing' }
BslReleaseStep >> projectName [

	^ projectName
]

{ #category : 'accessing' }
BslReleaseStep >> projectUrl [
	"github://owner/name, the repository I change"

	^ projectUrl
]

{ #category : 'running' }
BslReleaseStep >> runWith: aReleaseRunner [
	"Make my change through the repository access of aReleaseRunner; signal an error when it cannot be made"

	^ self subclassResponsibility
]

{ #category : 'initialization' }
BslReleaseStep >> setProject: aNode [

	projectName := aNode name.
	projectUrl := aNode projectUrl
]

{ #category : 'printing' }
BslReleaseStep >> text [
	"My description, after the project I change: 'Clap: create version v1.0.1'"

	^ '{1}: {2}' format: {
		  projectName.
		  self description }
]
