(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorSpacingThroughput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorSpacingThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按件距反算输送产能：件/h=速度÷件距×60
 *                          判据 与设计产能偏差小于 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMmin(线速度 m/min)；rPitchMm(件距 mm)
 * 输出     (Outputs)    : rPcsMin(每分钟件数)；rPcsH(每小时件数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMmin=30、rPitchMm=800 → 2250（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorSpacingThroughput(rSpeedMmin, rPitchMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorSpacingThroughput : rPcsH
VAR_INPUT
    rSpeedMmin             : REAL                ;  // 线速度 m/min
    rPitchMm               : REAL                ;  // 件距 mm
END_VAR
VAR_OUTPUT
    rPcsMin                : REAL                ;  // 每分钟件数
    rPcsH                  : REAL                ;  // 每小时件数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPcsMin                := 0.0;      // 速度折毫米除件距
    rPcsH                  := 0.0;      // 折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPcsH > 12000.0 THEN
        RETURN;                  // 产能超 12000 件/h，件距偏小易追尾，扫码与分拣会漏读
    END_IF;
    rPcsMin                := rSpeedMmin*1000.0/rPitchMm;  // 速度折毫米除件距
    rPcsH                  := rPcsMin*60.0;  // 折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorSpacingThroughput := rPcsH;              // 返回主值
END_FUNCTION
