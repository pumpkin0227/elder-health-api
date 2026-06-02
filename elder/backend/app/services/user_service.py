from app.schemas import child as child_schemas
import time
import uuid

# 模拟用户服务
def get_elders(child_id: str) -> child_schemas.EldersResponse:
    """获取绑定的老人列表"""
    # 模拟老人数据
    elders = [
        child_schemas.ElderItem(
            id="elder001",
            name="父亲",
            age=68,
            avatar="",
            isDefault=True
        ),
        child_schemas.ElderItem(
            id="elder002",
            name="母亲",
            age=65,
            avatar="",
            isDefault=False
        )
    ]
    
    return child_schemas.EldersResponse(
        elders=elders,
        total=len(elders)
    )

def bind_elder(data: child_schemas.BindElderRequest) -> child_schemas.BindElderResponse:
    """绑定老人"""
    # 模拟绑定过程
    elder_id = f"elder{str(uuid.uuid4())[:8]}"
    
    return child_schemas.BindElderResponse(
        success=True,
        elder_id=elder_id,
        message="老人绑定成功"
    )

def update_settings(child_id: str, data: child_schemas.SettingsRequest) -> child_schemas.SettingsResponse:
    """更新设置"""
    # 模拟更新过程
    
    return child_schemas.SettingsResponse(
        success=True,
        message="设置更新成功"
    )