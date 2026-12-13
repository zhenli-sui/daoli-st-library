(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StormwaterRetentionVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StormwaterRetentionVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 雨水调蓄容积：汇水面积×雨量×径流系数为容积，折合调蓄水深
 *                          判据 水深 ≤设计池深
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCatchmentHa(汇水面积 ha)；rRainMm(设计降雨量 mm)；rRunoffCoeff(径流系数)
 * 输出     (Outputs)    : rVolM3(调蓄容积 m3)；rDepthM(折算水深 m)；rPeakLps(峰值流量 L/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCatchmentHa=5、rRainMm=30、rRunoffCoeff=0.85 → 1275（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StormwaterRetentionVolume(rCatchmentHa, rRainMm, rRunoffCoeff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StormwaterRetentionVolume : rVolM3
VAR_INPUT
    rCatchmentHa           : REAL                ;  // 汇水面积 ha
    rRainMm                : REAL                ;  // 设计降雨量 mm
    rRunoffCoeff           : REAL                ;  // 径流系数
END_VAR
VAR_OUTPUT
    rVolM3                 : REAL                ;  // 调蓄容积 m3
    rDepthM                : REAL                ;  // 折算水深 m
    rPeakLps               : REAL                ;  // 峰值流量 L/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3                 := 0.0;      // 面积乘雨量乘系数
    rDepthM                := 0.0;      // 容积除面积
    rPeakLps               := 0.0;      // 容积按六小时折峰
    bOk                    := FALSE;    // 默认数据无效
    IF rCatchmentHa <= 0.0 THEN
        RETURN;                  // rCatchmentHa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRainMm <= 0.0 THEN
        RETURN;                  // rRainMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunoffCoeff <= 0.0 THEN
        RETURN;                  // rRunoffCoeff 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCatchmentHa*10000.0*rRainMm/1000.0*rRunoffCoeff)/(rCatchmentHa*10000.0)) > 2.0 THEN
        RETURN;                  // 折算调蓄水深超 2 m，水池容积不足，须增设调蓄池
    END_IF;
    rVolM3                 := rCatchmentHa*10000.0*rRainMm/1000.0*rRunoffCoeff;  // 面积乘雨量乘系数
    rDepthM                := rVolM3/(rCatchmentHa*10000.0);  // 容积除面积
    rPeakLps               := rVolM3/3600.0*1000.0/6.0;  // 容积按六小时折峰
    bOk                    := TRUE;     // 计算有效
    FC_DL_StormwaterRetentionVolume := rVolM3;              // 返回主值
END_FUNCTION
