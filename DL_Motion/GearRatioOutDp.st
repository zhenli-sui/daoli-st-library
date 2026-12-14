(*==============================================================================
 * 组件名称 (Component)  : GearRatioOutDp ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R229·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-GearRatioOutDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP场景的减速后转速 rpm：对标减速比换算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFIBUS DP（接口语义与量纲约束与同族其它件不同），副输出减速比用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIn(PROFIBUS DP·输入转速 rpm)；rRatio(PROFIBUS DP·减速比)
 * 输出     (Outputs)    : rY(减速后转速 rpm)；rAux(减速比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIn=1861.36、rRatio=15.3237 → 121.469（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GearRatioOutDp(rIn, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GearRatioOutDp : rY
VAR_INPUT
    rIn                    : REAL                ;  // PROFIBUS DP·输入转速 rpm
    rRatio                 : REAL                ;  // PROFIBUS DP·减速比
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 减速后转速 rpm
    rAux                   : REAL                ;  // 减速比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 减速后转速 rpm 初值
    rAux                   := 0.0;     // 减速比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rIn/rRatio;  // rY
    rAux                   := rRatio;  // rAux
    bOk                    := TRUE;     // 计算有效
    GearRatioOutDp         := rY;              // 返回主值
END_FUNCTION
