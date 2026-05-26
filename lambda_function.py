import json
import os
import boto3
from twilio.rest import Client

def lambda_handler(event, context):
    try:
        # Parse SNS message
        sns_message = json.loads(event['Records'][0]['Sns']['Message'])
        
        alarm_name    = sns_message.get('AlarmName', 'Unknown Alarm')
        state         = sns_message.get('NewStateValue', 'UNKNOWN')
        reason        = sns_message.get('NewStateReason', 'No reason provided')
        change_time   = sns_message.get('StateChangeTime', 'N/A')
        
        # Pick emoji based on state
        emoji = "🔴" if state == "ALARM" else "🟢" if state == "OK" else "🟡"
        
        # Build WhatsApp message body
        body = (
            f"{emoji} *EasyDispatch AWS Alert*\n\n"
            f"*Alarm:* {alarm_name}\n"
            f"*State:* {state}\n"
            f"*Reason:* {reason}\n"
            f"*Time:* {change_time}\n\n"
            f"*Dashboard:* https://console.aws.amazon.com/cloudwatch/home"
            f"?region=us-east-1#dashboards:name=EasyDispatch-Ops\n\n"
            f"*Runbook:* Check ECS tasks, RDS connections, and ALB target health."
        )
        
        # Send via Twilio
        client = Client(
            os.environ['TWILIO_SID'],
            os.environ['TWILIO_TOKEN']
        )
        
        message = client.messages.create(
            from_=f"whatsapp:{os.environ['TWILIO_FROM']}",
            to=f"whatsapp:{os.environ['ALERT_PHONE']}",
            body=body
        )
        
        print(f"✅ WhatsApp sent! SID: {message.sid}")
        return {'statusCode': 200, 'body': f'Message sent: {message.sid}'}
        
    except Exception as e:
        print(f"❌ Error sending WhatsApp: {str(e)}")
        raise e

 #       Add Environment Variables to Lambda in form of Key/Value
        TWILIO_SID	ACxxxxxxxxxxxxxxxxx (your Account SID)
        TWILIO_TOKEN	your_auth_token
        TWILIO_FROM	+14155238886
        ALERT_PHONE	+923001234567 (your WhatsApp number with country code)