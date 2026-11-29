resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "ci" {
  name = "novasphere-ci"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
        StringLike = {
          "token.actions.githubusercontent.com:sub" = "repo:ismaelgbadamassi34@108336782/novasphere-projet@1473271646:*"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ci_infra" {
  role       = aws_iam_role.ci.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

resource "aws_iam_role_policy" "ci_iam_projet" {
  name = "iam-roles-novasphere"
  role = aws_iam_role.ci.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "iam:*"
      Resource = [
        "arn:aws:iam::725800966484:role/novasphere-*-web",
        "arn:aws:iam::725800966484:instance-profile/novasphere-*-web"
      ]
    }]
  })
}

output "ci_role_arn" {
  value = aws_iam_role.ci.arn
}
