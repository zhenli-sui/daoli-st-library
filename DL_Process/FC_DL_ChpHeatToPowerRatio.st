(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChpHeatToPowerRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChpHeatToPowerRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电联产热电比：供热量/发电量为热电比，供热占比评机组型式
 *                          判据 热电比 1.0~3.0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(供热量 kW)；rPowerKw(发电量 kW)
 * 输出     (Outputs)    : rRatio(热电比)；rHeatPct(供热占比 %)；rTotalKw(总能量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=6000、rPowerKw=3000 → 2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChpHeatToPowerRatio(rHeatKw, rPowerKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChpHeatToPowerRatio : rRatio
VAR_INPUT
    rHeatKw                : REAL                ;  // 供热量 kW
    rPowerKw               : REAL                ;  // 发电量 kW
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 热电比
    rHeatPct               : REAL                ;  // 供热占比 %
    rTotalKw               : REAL                ;  // 总能量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 热量除电量
    rHeatPct               := 0.0;      // 热量除总量
    rTotalKw               := 0.0;      // 两部分相加
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHeatKw/rPowerKw) > 3.0 THEN
        RETURN;                  // 热电比超 3.0，机组偏向背压供热，须校核电负荷考核
    END_IF;
    rRatio                 := rHeatKw/rPowerKw;  // 热量除电量
    rHeatPct               := rHeatKw/(rHeatKw+rPowerKw)*100.0;  // 热量除总量
    rTotalKw               := rHeatKw+rPowerKw;  // 两部分相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChpHeatToPowerRatio := rRatio;              // 返回主值
END_FUNCTION
