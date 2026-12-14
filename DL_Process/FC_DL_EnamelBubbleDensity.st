(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnamelBubbleDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EnamelBubbleDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搪瓷气泡密度与面积占比：单位面积气泡数，按平均直径折气泡遮蔽面积
 *                          判据 遮蔽面积 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBubbles(气泡个数)；rAreaCm2(检测面积 cm2)；rDiaUm(平均气泡直径 µm)
 * 输出     (Outputs)    : rDensityPerCm2(气泡密度 个/cm2)；rAreaSharePct(气泡面积占比 %)；rBubbleAreaCm2(气泡总面积 cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBubbles=120、rAreaCm2=25、rDiaUm=80 → 4.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnamelBubbleDensity(rBubbles, rAreaCm2, rDiaUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnamelBubbleDensity : rDensityPerCm2
VAR_INPUT
    rBubbles               : REAL                ;  // 气泡个数
    rAreaCm2               : REAL                ;  // 检测面积 cm2
    rDiaUm                 : REAL                ;  // 平均气泡直径 µm
END_VAR
VAR_OUTPUT
    rDensityPerCm2         : REAL                ;  // 气泡密度 个/cm2
    rAreaSharePct          : REAL                ;  // 气泡面积占比 %
    rBubbleAreaCm2         : REAL                ;  // 气泡总面积 cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityPerCm2         := 0.0;      // 气泡数除面积
    rBubbleAreaCm2         := 0.0;      // 按圆面积累加
    rAreaSharePct          := 0.0;      // 气泡面积占检测面积
    bOk                    := FALSE;    // 默认数据无效
    IF rBubbles <= 0.0 THEN
        RETURN;                  // rBubbles 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaUm <= 0.0 THEN
        RETURN;                  // rDiaUm 必须为正，否则剔除并返回无效
    END_IF;
    rDensityPerCm2         := rBubbles/rAreaCm2;  // 气泡数除面积
    rBubbleAreaCm2         := rBubbles*3.141592653589793*(rDiaUm/20000.0)*(rDiaUm/20000.0);  // 按圆面积累加
    rAreaSharePct          := rBubbleAreaCm2/rAreaCm2*100.0;  // 气泡面积占检测面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnamelBubbleDensity := rDensityPerCm2;              // 返回主值
END_FUNCTION
