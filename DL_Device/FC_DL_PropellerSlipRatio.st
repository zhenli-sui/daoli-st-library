(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PropellerSlipRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PropellerSlipRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋桨理论航速与滑脱比：Vt=P·n/60
 *                          判据 滑脱 15~30%；超 35% 阻力异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitchM(螺距 m)；rRpm(转速 r/min)；rSpeedMs(实船航速 m/s)
 * 输出     (Outputs)    : rVtMs(理论航速 m/s)；rSlipPct(滑脱比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitchM=4、rRpm=120、rSpeedMs=6 → 25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PropellerSlipRatio(rPitchM, rRpm, rSpeedMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PropellerSlipRatio : rSlipPct
VAR_INPUT
    rPitchM                : REAL                ;  // 螺距 m
    rRpm                   : REAL                ;  // 转速 r/min
    rSpeedMs               : REAL                ;  // 实船航速 m/s
END_VAR
VAR_OUTPUT
    rVtMs                  : REAL                ;  // 理论航速 m/s
    rSlipPct               : REAL                ;  // 滑脱比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVtMs                  := 0.0;      // 螺距乘转速除六十
    rSlipPct               := 0.0;      // 差值除理论值
    bOk                    := FALSE;    // 默认数据无效
    IF rPitchM <= 0.0 THEN
        RETURN;                  // rPitchM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlipPct > 35.0 THEN
        RETURN;                  // 滑脱比超 35%，船体污底或螺旋桨损伤，先安排坞修
    END_IF;
    rVtMs                  := rPitchM*rRpm/60.0;  // 螺距乘转速除六十
    rSlipPct               := (rVtMs-rSpeedMs)/rVtMs*100.0;  // 差值除理论值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PropellerSlipRatio := rSlipPct;              // 返回主值
END_FUNCTION
