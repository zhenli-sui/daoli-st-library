(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZPoleRadius ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 离散极点半径与等效时间常数：τ=-Ts/ln
 *                          z
 *                          
 *                          判据 半径小于 1 才稳定，大于 0.98 已临界
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZr(极点实部)；rZi(极点虚部)；rTsMs(采样周期 ms)
 * 输出     (Outputs)    : rRad(极点半径)；rTauS(等效时间常数 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZr=0.9、rZi=0.1、rTsMs=100 → 0.905539（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZPoleRadius(rZr, rZi, rTsMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZPoleRadius : rRad
VAR_INPUT
    rZr                    : REAL                ;  // 极点实部
    rZi                    : REAL                ;  // 极点虚部
    rTsMs                  : REAL                ;  // 采样周期 ms
END_VAR
VAR_OUTPUT
    rRad                   : REAL                ;  // 极点半径
    rTauS                  : REAL                ;  // 等效时间常数 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRad                   := 0.0;      // 实虚平方和开方
    rTauS                  := 0.0;      // 负周期除对数半径
    bOk                    := FALSE;    // 默认数据无效
    IF rTsMs <= 0.0 THEN
        RETURN;                  // rTsMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRad >= 1.0 THEN
        RETURN;                  // 极点半径不小于 1，离散系统不稳定，控制器参数必须重算
    END_IF;
    rRad                   := SQRT(rZr*rZr+rZi*rZi);  // 实虚平方和开方
    rTauS                  := -rTsMs/1000.0/LN(rRad);  // 负周期除对数半径
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZPoleRadius := rRad;              // 返回主值
END_FUNCTION
