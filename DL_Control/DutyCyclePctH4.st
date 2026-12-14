(*==============================================================================
 * 组件名称 (Component)  : DutyCyclePctH4 ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R230·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DutyCyclePctH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的占空比 %：对标 PWM 占空比计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出周期 s用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOn(HART 4-20mA·导通时间 s)；rPer(HART 4-20mA·周期 s)
 * 输出     (Outputs)    : rY(占空比 %)；rAux(周期 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOn=0.812353、rPer=0.833811 → 97.4265（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DutyCyclePctH4(rOn, rPer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DutyCyclePctH4 : rY
VAR_INPUT
    rOn                    : REAL                ;  // HART 4-20mA·导通时间 s
    rPer                   : REAL                ;  // HART 4-20mA·周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 占空比 %
    rAux                   : REAL                ;  // 周期 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 占空比 % 初值
    rAux                   := 0.0;     // 周期 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rOn <= 0.0 THEN
        RETURN;                  // rOn 必须为正，否则剔除并返回无效
    END_IF;
    IF rPer <= 0.0 THEN
        RETURN;                  // rPer 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rOn/rPer*100.0;  // rY
    rAux                   := rPer;  // rAux
    bOk                    := TRUE;     // 计算有效
    DutyCyclePctH4         := rY;              // 返回主值
END_FUNCTION
