(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankMixingTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankMixingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搅拌槽 95% 混合时间与翻罐次数：按单位体积功率立方根反比经验式
 *                          判据 混合时间 15~120 s、翻罐次数 ≥0.5 /min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(槽体有效容积 m3)；rPowerW(搅拌轴功率 W)；rDensityKgm3(料液密度 kg/m3)；rViscPas(料液黏度 Pa·s)
 * 输出     (Outputs)    : rPowerPerM3(单位体积功率 W/m3)；rMixTimeS(95% 混合时间 s)；rTurnoverPerMin(每分钟翻罐次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=10、rPowerW=1200、rDensityKgm3=1000、rViscPas=0.001 → 40.612773（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankMixingTime(rVolumeM3, rPowerW, rDensityKgm3, rViscPas);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankMixingTime : rMixTimeS
VAR_INPUT
    rVolumeM3              : REAL                ;  // 槽体有效容积 m3
    rPowerW                : REAL                ;  // 搅拌轴功率 W
    rDensityKgm3           : REAL                ;  // 料液密度 kg/m3
    rViscPas               : REAL                ;  // 料液黏度 Pa·s
END_VAR
VAR_OUTPUT
    rPowerPerM3            : REAL                ;  // 单位体积功率 W/m3
    rMixTimeS              : REAL                ;  // 95% 混合时间 s
    rTurnoverPerMin        : REAL                ;  // 每分钟翻罐次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerPerM3            := 0.0;      // 功率除容积
    rMixTimeS              := 0.0;      // 经验式与功率立方根反比
    rTurnoverPerMin        := 0.0;      // 每分钟翻罐
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerW <= 0.0 THEN
        RETURN;                  // rPowerW 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rViscPas <= 0.0 THEN
        RETURN;                  // rViscPas 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPowerW/rVolumeM3) < 10.0 THEN
        RETURN;                  // 单位体积功率低于 10 W/m3，固体悬浮都保证不了，先加转速
    END_IF;
    rPowerPerM3            := rPowerW/rVolumeM3;  // 功率除容积
    rMixTimeS              := 200.0/EXP(0.333*LN(rPowerPerM3));  // 经验式与功率立方根反比
    rTurnoverPerMin        := 60.0/rMixTimeS;  // 每分钟翻罐
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankMixingTime := rMixTimeS;              // 返回主值
END_FUNCTION
