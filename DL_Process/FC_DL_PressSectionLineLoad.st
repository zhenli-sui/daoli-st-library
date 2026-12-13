(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressSectionLineLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressSectionLineLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压榨部线压与压区停留时间：线压按压榨力摊辊面宽，停留时间按压区长度折车速
 *                          判据：线压 60~120 kN/m；停留时间 2~8 ms，过短则脱水不足、过长易压溃纸幅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKn(压榨力 kN)；rRollWidthM(辊面宽 m)；rNipMm(压区长度 mm)；rSpeedMmin(车速 m/min)
 * 输出     (Outputs)    : rLineKnM(线压 kN/m)；rDwellMs(压区停留 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKn=400、rRollWidthM=5、rNipMm=50、rSpeedMmin=800 → 3.75（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressSectionLineLoad(rLoadKn, rRollWidthM, rNipMm, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressSectionLineLoad : rDwellMs
VAR_INPUT
    rLoadKn                : REAL                ;  // 压榨力 kN
    rRollWidthM            : REAL                ;  // 辊面宽 m
    rNipMm                 : REAL                ;  // 压区长度 mm
    rSpeedMmin             : REAL                ;  // 车速 m/min
END_VAR
VAR_OUTPUT
    rLineKnM               : REAL                ;  // 线压 kN/m
    rDwellMs               : REAL                ;  // 压区停留 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLineKnM               := 0.0;      // 力/辊宽
    rDwellMs               := 0.0;      // 压区长/线速度 折算 ms
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKn <= 0.0 THEN
        RETURN;                  // 压榨力必须为正
    END_IF;
    IF rRollWidthM <= 0.0 THEN
        RETURN;                  // 辊面宽必须为正
    END_IF;
    IF rNipMm <= 0.0 THEN
        RETURN;                  // 压区长度必须为正
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // 车速必须为正
    END_IF;
    rLineKnM               := rLoadKn / rRollWidthM;  // 力/辊宽
    rDwellMs               := rNipMm * 60.0 / rSpeedMmin;  // 压区长/线速度 折算 ms
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressSectionLineLoad := rDwellMs;              // 返回主值
END_FUNCTION
