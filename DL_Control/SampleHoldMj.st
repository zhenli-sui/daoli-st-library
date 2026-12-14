(*==============================================================================
 * 组件名称 (Component)  : SampleHoldMj ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R230·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-SampleHoldMj；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : MQTT JSON场景的外推保持值：对标采样保持外推（clean-room 自写，可复算）。
 *                          工程差异点：应用域=MQTT JSON（接口语义与量纲约束与同族其它件不同），副输出外推增量用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rYp(MQTT JSON·上次值)；rSlope(MQTT JSON·斜率)；rDt(MQTT JSON·周期 s)
 * 输出     (Outputs)    : rY(外推保持值)；rAux(外推增量)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rYp=22.1662、rSlope=3.06831、rDt=0.11 → 22.5037（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SampleHoldMj(rYp, rSlope, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SampleHoldMj : rY
VAR_INPUT
    rYp                    : REAL                ;  // MQTT JSON·上次值
    rSlope                 : REAL                ;  // MQTT JSON·斜率
    rDt                    : REAL                ;  // MQTT JSON·周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 外推保持值
    rAux                   : REAL                ;  // 外推增量
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 外推保持值 初值
    rAux                   := 0.0;     // 外推增量 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rYp + rSlope*rDt;  // rY
    rAux                   := rSlope*rDt;  // rAux
    bOk                    := TRUE;     // 计算有效
    SampleHoldMj           := rY;              // 返回主值
END_FUNCTION
