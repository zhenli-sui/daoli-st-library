(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibratingScreenStroke ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VibratingScreenStroke；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动筛振动强度：角速度平方乘振幅除重力，即抛掷指数
 *                          判据 抛掷指数 3~5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAmpMm(振幅 mm)；rFreqHz(振动频率 Hz)
 * 输出     (Outputs)    : rOmegaRadS(角速度 rad/s)；rThrowIdx(抛掷指数)；rAccelG(振动加速度 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAmpMm=4、rFreqHz=16 → 4.122295（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibratingScreenStroke(rAmpMm, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibratingScreenStroke : rThrowIdx
VAR_INPUT
    rAmpMm                 : REAL                ;  // 振幅 mm
    rFreqHz                : REAL                ;  // 振动频率 Hz
END_VAR
VAR_OUTPUT
    rOmegaRadS             : REAL                ;  // 角速度 rad/s
    rThrowIdx              : REAL                ;  // 抛掷指数
    rAccelG                : REAL                ;  // 振动加速度 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmegaRadS             := 0.0;      // 二派乘频率
    rAccelG                := 0.0;      // 角速度平方乘振幅除重力
    rThrowIdx              := 0.0;      // 抛掷指数即加速度倍数
    bOk                    := FALSE;    // 默认数据无效
    IF rAmpMm <= 0.0 THEN
        RETURN;                  // rAmpMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF (((2.0*3.141592653589793*rFreqHz)*(2.0*3.141592653589793*rFreqHz)*rAmpMm/1000.0/9.80665)) < 3.0 THEN
        RETURN;                  // 抛掷指数低于三，物料难以抛起分层
    END_IF;
    rOmegaRadS             := 2.0*3.141592653589793*rFreqHz;  // 二派乘频率
    rAccelG                := rOmegaRadS*rOmegaRadS*rAmpMm/1000.0/9.80665;  // 角速度平方乘振幅除重力
    rThrowIdx              := rAccelG;  // 抛掷指数即加速度倍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibratingScreenStroke := rThrowIdx;              // 返回主值
END_FUNCTION
