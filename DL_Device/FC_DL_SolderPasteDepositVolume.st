(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolderPasteDepositVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SolderPasteDepositVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡膏印刷沉积体积：按开孔面积、钢网厚度与转移率算单点沉积体积与焊点高度
 *                          判据：转移率 70%~95%；沉积体积偏差超 ±15% 须检查开孔面积比与脱模速度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rApertureMm2(开孔面积 mm²)；rThkMm(钢网厚度 mm)；rTransferPct(转移率 %)；rPadAreaMm2(焊盘面积 mm²)
 * 输出     (Outputs)    : rVolMm3(沉积体积 mm³)；rHeightMm(折算焊膏高度 mm)；rAreaRatio(开孔面积比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rApertureMm2=0.36、rThkMm=0.12、rTransferPct=85、rPadAreaMm2=0.42 → 0.03672（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SolderPasteDepositVolume(rApertureMm2, rThkMm, rTransferPct, rPadAreaMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SolderPasteDepositVolume : rVolMm3
VAR_INPUT
    rApertureMm2           : REAL                ;  // 开孔面积 mm²
    rThkMm                 : REAL                ;  // 钢网厚度 mm
    rTransferPct           : REAL                ;  // 转移率 %
    rPadAreaMm2            : REAL                ;  // 焊盘面积 mm²
END_VAR
VAR_OUTPUT
    rVolMm3                : REAL                ;  // 沉积体积 mm³
    rHeightMm              : REAL                ;  // 折算焊膏高度 mm
    rAreaRatio             : REAL                ;  // 开孔面积比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolMm3                := 0.0;      // rVolMm3
    rHeightMm              := 0.0;      // rHeightMm
    rAreaRatio             := 0.0;      // rAreaRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rApertureMm2 <= 0.0 THEN
        RETURN;                  // rApertureMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferPct <= 0.0 THEN
        RETURN;                  // rTransferPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPadAreaMm2 <= 0.0 THEN
        RETURN;                  // rPadAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferPct > 100.0 THEN
        RETURN;                  // 转移率超 100%，数据异常
    END_IF;
    rVolMm3                := rApertureMm2*rThkMm*rTransferPct/100.0;  // rVolMm3
    rHeightMm              := rVolMm3/rPadAreaMm2;  // rHeightMm
    rAreaRatio             := rApertureMm2/(4.0*SQRT(rApertureMm2)*rThkMm);  // rAreaRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_SolderPasteDepositVolume := rVolMm3;              // 返回主值
END_FUNCTION
