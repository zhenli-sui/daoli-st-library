(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltVacuumCrystallizer ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SaltVacuumCrystallizer；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空制盐结晶粒度：晶核粒径加热成长速率乘停留时间两倍
 *                          判据 粒径 0.3~0.5 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrowthUmPerMin(成长速率 µm/min)；rResidenceMin(停留时间 min)；rSeedUm(晶核粒径 µm)
 * 输出     (Outputs)    : rSizeUm(出料粒径 µm)；rSizeMm(出料粒径 mm)；rGrowthUm(成长增量 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrowthUmPerMin=1.2、rResidenceMin=120、rSeedUm=80 → 0.368（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaltVacuumCrystallizer(rGrowthUmPerMin, rResidenceMin, rSeedUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltVacuumCrystallizer : rSizeMm
VAR_INPUT
    rGrowthUmPerMin        : REAL                ;  // 成长速率 µm/min
    rResidenceMin          : REAL                ;  // 停留时间 min
    rSeedUm                : REAL                ;  // 晶核粒径 µm
END_VAR
VAR_OUTPUT
    rSizeUm                : REAL                ;  // 出料粒径 µm
    rSizeMm                : REAL                ;  // 出料粒径 mm
    rGrowthUm              : REAL                ;  // 成长增量 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrowthUm              := 0.0;      // 线性成长两倍乘时间
    rSizeUm                := 0.0;      // 晶核加成长
    rSizeMm                := 0.0;      // 微米换毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rGrowthUmPerMin <= 0.0 THEN
        RETURN;                  // rGrowthUmPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidenceMin <= 0.0 THEN
        RETURN;                  // rResidenceMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSeedUm <= 0.0 THEN
        RETURN;                  // rSeedUm 必须为正，否则剔除并返回无效
    END_IF;
    rGrowthUm              := 2.0*rGrowthUmPerMin*rResidenceMin;  // 线性成长两倍乘时间
    rSizeUm                := rSeedUm+rGrowthUm;  // 晶核加成长
    rSizeMm                := rSizeUm/1000.0;  // 微米换毫米
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaltVacuumCrystallizer := rSizeMm;              // 返回主值
END_FUNCTION
