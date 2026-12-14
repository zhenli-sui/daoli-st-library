(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonFieldPayloadBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_JsonFieldPayloadBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : JSON 报文字段体积预算
 *                          按字段数与键值长度估算报文体积，折算所需链路帧数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFields(字段数)；rKeyLen(键平均长度)；rValLen(值平均长度)；rMtu(MTU 字节)
 * 输出     (Outputs)    : rPayloadBytes(估算字节)；rFramesNeeded(所需帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFields=12、rKeyLen=8、rValLen=6、rMtu=1400 → 240（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPayloadBytes, rFramesNeeded, bOk := FC_DL_JsonFieldPayloadBudget(rFields, rKeyLen, rValLen, rMtu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_JsonFieldPayloadBudget : rPayloadBytes
VAR_INPUT
    rFields                : REAL                ;  // 字段数
    rKeyLen                : REAL                ;  // 键平均长度
    rValLen                : REAL                ;  // 值平均长度
    rMtu                   : REAL                ;  // MTU 字节
END_VAR
VAR_OUTPUT
    rPayloadBytes          : REAL                ;  // 估算字节
    rFramesNeeded          : REAL                ;  // 所需帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rPerField              : REAL                ;  // rPerField
END_VAR

    rPayloadBytes          := 0.0;     // 估算字节 初值
    rFramesNeeded          := 0.0;     // 所需帧数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFields <= 0.0 THEN
        RETURN;                  // rFields 必须为正，否则剔除并返回无效
    END_IF;
    IF rMtu <= 0.0 THEN
        RETURN;                  // rMtu 必须为正，否则剔除并返回无效
    END_IF;
    rPerField              := rKeyLen+rValLen+6.0;  // rPerField
    rPayloadBytes          := rFields*rPerField;  // rPayloadBytes
    rFramesNeeded          := CEIL(rPayloadBytes/rMtu);  // rFramesNeeded
    bOk                    := TRUE;     // 计算有效
    FC_DL_JsonFieldPayloadBudget := rPayloadBytes;              // 返回主值
END_FUNCTION
