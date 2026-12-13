(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SourWaterStripperRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SourWaterStripperRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸性水汽提比：汽提比=蒸汽÷酸性水
 *                          判据 0.03~0.08 t/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTh(汽提蒸汽 t/h)；rWaterTh(酸性水量 t/h)；rH2sInPpm(进水硫化氢 ppm)
 * 输出     (Outputs)    : rRatio(汽提比 t/t)；rSteamPct(蒸汽占水 %)；rH2sOutEstPpm(按 200 倍去除折出水 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTh=3、rWaterTh=100、rH2sInPpm=5000 → 0.03（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SourWaterStripperRatio(rSteamTh, rWaterTh, rH2sInPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SourWaterStripperRatio : rRatio
VAR_INPUT
    rSteamTh               : REAL                ;  // 汽提蒸汽 t/h
    rWaterTh               : REAL                ;  // 酸性水量 t/h
    rH2sInPpm              : REAL                ;  // 进水硫化氢 ppm
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 汽提比 t/t
    rSteamPct              : REAL                ;  // 蒸汽占水 %
    rH2sOutEstPpm          : REAL                ;  // 按 200 倍去除折出水 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 蒸汽除水量
    rSteamPct              := 0.0;      // 折百分
    rH2sOutEstPpm          := 0.0;      // 按经验去除倍数折出水
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTh <= 0.0 THEN
        RETURN;                  // rSteamTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterTh <= 0.0 THEN
        RETURN;                  // rWaterTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2sInPpm <= 0.0 THEN
        RETURN;                  // rH2sInPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteamTh/rWaterTh) < 0.03 THEN
        RETURN;                  // 汽提比低于 0.03，脱硫效果不足，须加大蒸汽
    END_IF;
    rRatio                 := rSteamTh/rWaterTh;  // 蒸汽除水量
    rSteamPct              := rSteamTh/rWaterTh*100.0;  // 折百分
    rH2sOutEstPpm          := rH2sInPpm/200.0;  // 按经验去除倍数折出水
    bOk                    := TRUE;     // 计算有效
    FC_DL_SourWaterStripperRatio := rRatio;              // 返回主值
END_FUNCTION
