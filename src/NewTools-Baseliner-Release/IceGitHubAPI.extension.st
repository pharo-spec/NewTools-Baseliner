Extension { #name : 'IceGitHubAPI' }

{ #category : '*NewTools-Baseliner-Release' }
IceGitHubAPI >> canPushTo: owner project: projectName [
	"Whether the authenticated user may push to the GitHub repository owner/projectName. GitHub tells the permissions to an authenticated user only: anonymously the answer is false"

	| permissions |
	permissions := (self getRepository: owner project: projectName) at: 'permissions' ifAbsent: [ ^ false ].
	^ permissions at: 'push' ifAbsent: [ false ]
]
