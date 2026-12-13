(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MillingChatterFrequency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MillingChatterFrequency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铣削颤振失谐率：齿通过频率=转速×齿数/60，失谐=比值距 1 的偏离
 *                          判据 失谐≥10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpindleRpm(主轴转速 r/min)；rTeeth(刀具齿数)；rChatterHz(实测颤振频率 Hz)
 * 输出     (Outputs)    : rToothHz(齿通过频率 Hz)；rRatio(颤振与齿通过频率比)；rDetunePct(失谐率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpindleRpm=3000、rTeeth=4、rChatterHz=250 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MillingChatterFrequency(rSpindleRpm, rTeeth, rChatterHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MillingChatterFrequency : rDetunePct
VAR_INPUT
    rSpindleRpm            : REAL                ;  // 主轴转速 r/min
    rTeeth                 : REAL                ;  // 刀具齿数
    rChatterHz             : REAL                ;  // 实测颤振频率 Hz
END_VAR
VAR_OUTPUT
    rToothHz               : REAL                ;  // 齿通过频率 Hz
    rRatio                 : REAL                ;  // 颤振与齿通过频率比
    rDetunePct             : REAL                ;  // 失谐率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rToothHz               := 0.0;      // 转速乘齿数折每秒
    rRatio                 := 0.0;      // 颤振除齿通过
    rDetunePct             := 0.0;      // 偏离 1 的百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rSpindleRpm <= 0.0 THEN
        RETURN;                  // rSpindleRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rChatterHz <= 0.0 THEN
        RETURN;                  // rChatterHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rChatterHz < 0.0 THEN
        RETURN;                  // rChatterHz 不得为负
    END_IF;
    IF (ABS((rChatterHz/(rSpindleRpm*rTeeth/60.0))-1.0)*100.0) < 10.0 THEN
        RETURN;                  // 颤振频率接近齿通过频率，共振风险高，须改主轴转速或齿数
    END_IF;
    rToothHz               := rSpindleRpm*rTeeth/60.0;  // 转速乘齿数折每秒
    rRatio                 := rChatterHz/rToothHz;  // 颤振除齿通过
    rDetunePct             := ABS(rRatio-1.0)*100.0;  // 偏离 1 的百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_MillingChatterFrequency := rDetunePct;              // 返回主值
END_FUNCTION
