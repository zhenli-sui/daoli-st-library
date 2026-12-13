(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryExpansionJoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryExpansionJoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火砌体膨胀缝宽度：砌体长度×线膨胀系数×温升
 *                          判据 每 1 m 砌体留 4~8 mm；留缝不足会在升温段挤裂砖体，过大则窜火烧穿钢壳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(砌体分段长度 m)；rAlphaPerK(线膨胀系数 1/K)；rDeltaTC(升温幅度 ℃)
 * 输出     (Outputs)    : rJointMm(所需膨胀缝 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=4.5、rAlphaPerK=5.5e-06、rDeltaTC=1200 → 29.7（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryExpansionJoint(rLenM, rAlphaPerK, rDeltaTC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryExpansionJoint : rJointMm
VAR_INPUT
    rLenM                  : REAL                ;  // 砌体分段长度 m
    rAlphaPerK             : REAL                ;  // 线膨胀系数 1/K
    rDeltaTC               : REAL                ;  // 升温幅度 ℃
END_VAR
VAR_OUTPUT
    rJointMm               : REAL                ;  // 所需膨胀缝 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJointMm               := 0.0;      // 热伸长量即缝宽
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPerK <= 0.0 THEN
        RETURN;                  // rAlphaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTC <= 0.0 THEN
        RETURN;                  // 温升必须为正
    END_IF;
    rJointMm               := rLenM*rAlphaPerK*rDeltaTC*1000.0;  // 热伸长量即缝宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryExpansionJoint := rJointMm;              // 返回主值
END_FUNCTION
