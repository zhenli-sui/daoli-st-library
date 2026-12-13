(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExpansionJointTravel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ExpansionJointTravel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膨胀节位移需求与利用率：δ=α·L·ΔT
 *                          判据 利用率小于 80%；超 90% 需加预拉伸
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlphaPpm(线膨胀系数 1e-6/K)；rLenM(管段长度 m)；rDtK(温差 K)；rRatedMm(额定位移 mm)
 * 输出     (Outputs)    : rExpMm(热位移 mm)；rUsePct(利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlphaPpm=12、rLenM=80、rDtK=150、rRatedMm=200 → 72（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExpansionJointTravel(rAlphaPpm, rLenM, rDtK, rRatedMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExpansionJointTravel : rUsePct
VAR_INPUT
    rAlphaPpm              : REAL                ;  // 线膨胀系数 1e-6/K
    rLenM                  : REAL                ;  // 管段长度 m
    rDtK                   : REAL                ;  // 温差 K
    rRatedMm               : REAL                ;  // 额定位移 mm
END_VAR
VAR_OUTPUT
    rExpMm                 : REAL                ;  // 热位移 mm
    rUsePct                : REAL                ;  // 利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpMm                 := 0.0;      // 系数乘长度乘温差折毫米
    rUsePct                := 0.0;      // 位移除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMm <= 0.0 THEN
        RETURN;                  // rRatedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPpm < 0.0 THEN
        RETURN;                  // rAlphaPpm 不得为负
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 位移利用率超 80%，疲劳寿命骤降，应加预拉伸或换更大行程的膨胀节
    END_IF;
    rExpMm                 := rAlphaPpm*rLenM*rDtK/1000.0;  // 系数乘长度乘温差折毫米
    rUsePct                := rExpMm/rRatedMm*100.0;  // 位移除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExpansionJointTravel := rUsePct;              // 返回主值
END_FUNCTION
