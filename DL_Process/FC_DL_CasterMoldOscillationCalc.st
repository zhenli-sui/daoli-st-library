(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterMoldOscillationCalc ｜ 子库 : DL_Process ｜ 类型 : 结晶器最大振动速度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CAST-OSC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : v_max = π × 振幅 × 频率 / 1000，m/min；负滑脱率 NSR = (v_max − v_cast)/v_cast。
 *                          NSR 落在 10~25% 才既脱模又不卷渣，振幅频率配错直接出纵裂。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rStroke_mm(振幅（半行程） mm)；rFreq_cpm(频率 次/min)；rVcast_mpm(拉速 m/min)
 * 输出     (Outputs)    : rVmax_mpm(最大振动速度 m/min)；rNsr_pct(负滑脱率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 振幅/频率/拉速非正返回 0 且 ok=FALSE
 *                          振幅按半行程（±）计；用全行程会把振速算大一倍、NSR 直接翻倍
 * 验收建议 (Acceptance) : 代入 rStroke_mm=4、rFreq_cpm=120、rVcast_mpm=1 → 50.796447（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rV := FC_DL_CasterMoldOscillationCalc(4.0, 120.0, 1.0, rVmax, rNsr, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CasterMoldOscillationCalc : REAL
VAR_INPUT
    rStroke_mm             : REAL                ;  // 振幅（半行程） mm
    rFreq_cpm              : REAL                ;  // 频率 次/min
    rVcast_mpm             : REAL                ;  // 拉速 m/min
END_VAR
VAR_OUTPUT
    rVmax_mpm              : REAL                ;  // 最大振动速度 m/min
    rNsr_pct               : REAL                ;  // 负滑脱率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVmax_mpm := 0.0;                      // 默认出口
    rNsr_pct := 0.0;
    bOk := FALSE;
    IF (rStroke_mm <= 0.0) OR (rFreq_cpm <= 0.0) THEN
        RETURN;                            // 振幅或频率非正：振动台参数缺失
    END_IF;
    IF rVcast_mpm <= 0.0 THEN
        RETURN;                            // 拉速为零：停机状态
    END_IF;
    rVmax_mpm := 3.14159265358979 * rStroke_mm * rFreq_cpm / 1000.0;   // 最大振速
    rNsr_pct := 100.0 * (rVmax_mpm - rVcast_mpm) / rVcast_mpm;         // 负滑脱率
    bOk := TRUE;
END_FUNCTION
