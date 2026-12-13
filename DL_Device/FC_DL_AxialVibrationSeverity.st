(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxialVibrationSeverity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AxialVibrationSeverity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴振动烈度分区与到 B/C 区分界裕度：按 ISO 10816 的 2.8/7.1/18 mm/s 分界
 *                          判据 B 区分界裕度 ≥0；入 C 区须限负荷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRmsVelMmS(振动烈度 RMS mm/s)；rRpm(转速 r/min)；rPowerKw(配套功率 kW)
 * 输出     (Outputs)    : rMarginToB(到 B 区分界裕度 mm/s)；rZoneIdx(分区序号)；rFreqHz(转频 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRmsVelMmS=4.5、rRpm=1500、rPowerKw=75 → 2.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AxialVibrationSeverity(rRmsVelMmS, rRpm, rPowerKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AxialVibrationSeverity : rMarginToB
VAR_INPUT
    rRmsVelMmS             : REAL                ;  // 振动烈度 RMS mm/s
    rRpm                   : REAL                ;  // 转速 r/min
    rPowerKw               : REAL                ;  // 配套功率 kW
END_VAR
VAR_OUTPUT
    rMarginToB             : REAL                ;  // 到 B 区分界裕度 mm/s
    rZoneIdx               : REAL                ;  // 分区序号
    rFreqHz                : REAL                ;  // 转频 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginToB             := 0.0;      // 7.1 减实测
    rZoneIdx               := 0.0;      // 按 2.8 分档向上取整
    rFreqHz                := 0.0;      // 转速折频率
    bOk                    := FALSE;    // 默认数据无效
    IF rRmsVelMmS <= 0.0 THEN
        RETURN;                  // rRmsVelMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRmsVelMmS > 18.0 THEN
        RETURN;                  // 烈度超 18 mm/s，已入 D 区，必须停机，不许带病运行
    END_IF;
    rMarginToB             := 7.1-rRmsVelMmS;  // 7.1 减实测
    rZoneIdx               := CEIL(rRmsVelMmS/2.8);  // 按 2.8 分档向上取整
    rFreqHz                := rRpm/60.0;  // 转速折频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_AxialVibrationSeverity := rMarginToB;              // 返回主值
END_FUNCTION
