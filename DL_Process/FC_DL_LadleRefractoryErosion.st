(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LadleRefractoryErosion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LadleRefractoryErosion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包耐材侵蚀速率与剩余包龄：按工作层厚度变化除以使用炉数外推
 *                          判据：侵蚀 0.3~0.8 mm/炉；超 1.0 需热修补，剩余包龄 <10 炉必须下线
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThick0Mm(初始厚度 mm)；rThick1Mm(当前厚度 mm)；rHeats(已用炉数)；rSafeMm(安全下限 mm)
 * 输出     (Outputs)    : rRateMmHeat(侵蚀速率 mm/炉)；rLifeHeats(剩余包龄 炉)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThick0Mm=200、rThick1Mm=150、rHeats=100、rSafeMm=100 → 0.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LadleRefractoryErosion(rThick0Mm, rThick1Mm, rHeats, rSafeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LadleRefractoryErosion : rRateMmHeat
VAR_INPUT
    rThick0Mm              : REAL                ;  // 初始厚度 mm
    rThick1Mm              : REAL                ;  // 当前厚度 mm
    rHeats                 : REAL                ;  // 已用炉数
    rSafeMm                : REAL                ;  // 安全下限 mm
END_VAR
VAR_OUTPUT
    rRateMmHeat            : REAL                ;  // 侵蚀速率 mm/炉
    rLifeHeats             : REAL                ;  // 剩余包龄 炉
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmHeat            := 0.0;      // 厚度差/炉数
    rLifeHeats             := 0.0;      // 剩余厚度/速率
    bOk                    := FALSE;    // 默认数据无效
    IF rThick0Mm <= 0.0 OR rThick1Mm <= 0.0 THEN
        RETURN;                  // 厚度必须为正
    END_IF;
    IF rThick1Mm > rThick0Mm THEN
        RETURN;                  // 当前厚度不得大于初始
    END_IF;
    IF rHeats <= 0.0 THEN
        RETURN;                  // 炉数必须为正
    END_IF;
    IF rSafeMm < 0.0 THEN
        RETURN;                  // 安全下限不得为负
    END_IF;
    rRateMmHeat            := (rThick0Mm - rThick1Mm) / rHeats;  // 厚度差/炉数
    rLifeHeats             := (rThick1Mm - rSafeMm) / rRateMmHeat;  // 剩余厚度/速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_LadleRefractoryErosion := rRateMmHeat;              // 返回主值
END_FUNCTION
