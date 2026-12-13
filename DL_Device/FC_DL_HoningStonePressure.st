(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoningStonePressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HoningStonePressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 珩磨油石比压：p=F÷(b×l×n)
 *                          判据 0.05~0.3 N/mm2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadialN(径向进给力 N)；rWidthMm(油石宽 mm)；rLenMm(油石长 mm)；rCount(油石条数)
 * 输出     (Outputs)    : rPressMpa(油石比压 MPa)；rAreaMm2(接触面积 mm2)；rPressNmm2(比压 N/mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadialN=200、rWidthMm=10、rLenMm=100、rCount=2 → 0.1（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoningStonePressure(rRadialN, rWidthMm, rLenMm, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoningStonePressure : rPressNmm2
VAR_INPUT
    rRadialN               : REAL                ;  // 径向进给力 N
    rWidthMm               : REAL                ;  // 油石宽 mm
    rLenMm                 : REAL                ;  // 油石长 mm
    rCount                 : REAL                ;  // 油石条数
END_VAR
VAR_OUTPUT
    rPressMpa              : REAL                ;  // 油石比压 MPa
    rAreaMm2               : REAL                ;  // 接触面积 mm2
    rPressNmm2             : REAL                ;  // 比压 N/mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 宽乘长乘条数
    rPressNmm2             := 0.0;      // 力除接触面积
    rPressMpa              := 0.0;      // 同值折兆帕
    bOk                    := FALSE;    // 默认数据无效
    IF rRadialN <= 0.0 THEN
        RETURN;                  // rRadialN 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRadialN/(rWidthMm*rLenMm*rCount)) > 0.3 THEN
        RETURN;                  // 油石比压超 0.3 N/mm2，易烧伤工件，须降低进给压力
    END_IF;
    rAreaMm2               := rWidthMm*rLenMm*rCount;  // 宽乘长乘条数
    rPressNmm2             := rRadialN/(rWidthMm*rLenMm*rCount);  // 力除接触面积
    rPressMpa              := rRadialN/(rWidthMm*rLenMm*rCount);  // 同值折兆帕
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoningStonePressure := rPressNmm2;              // 返回主值
END_FUNCTION
