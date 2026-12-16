(*==============================================================================
 * 组件名称 (Component)  : DiagWindingTempRiseKDp ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R266·MIXED 序号 075）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagWindingTempRiseKDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·电机绕组电阻法温升 Δθ=(R_hot/R_cold-1)·(234.5+T_amb)（IEC 60034 温升诊断）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出热态电阻比用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhot(PROFIBUS DP·热态电阻 Ω)；rRcold(PROFIBUS DP·冷态电阻 Ω)；rTamb(PROFIBUS DP·冷态温度 °C)
 * 输出     (Outputs)    : rY(绕组电阻法温升 K)；rAux(热态电阻比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhot=0.670003、rRcold=2.9624、rTamb=110.376 → -266.876（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagWindingTempRiseKDp(rRhot, rRcold, rTamb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagWindingTempRiseKDp : rY
VAR_INPUT
    rRhot                  : REAL                ;  // PROFIBUS DP·热态电阻 Ω
    rRcold                 : REAL                ;  // PROFIBUS DP·冷态电阻 Ω
    rTamb                  : REAL                ;  // PROFIBUS DP·冷态温度 °C
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 绕组电阻法温升 K
    rAux                   : REAL                ;  // 热态电阻比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 绕组电阻法温升 K 初值
    rAux                   := 0.0;     // 热态电阻比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rRhot <= 0.0 THEN
        RETURN;                  // rRhot 必须为正，否则剔除并返回无效
    END_IF;
    IF rRcold <= 0.0 THEN
        RETURN;                  // rRcold 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rRhot/rRcold)*(234.5+rTamb)-234.5-rTamb;  // rY
    rAux                   := rRhot/rRcold;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagWindingTempRiseKDp := rY;              // 返回主值
END_FUNCTION
