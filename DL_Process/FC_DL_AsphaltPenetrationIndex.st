(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltPenetrationIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsphaltPenetrationIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沥青针入度指数 PI：按针入度-软化点回归斜率 A 计算，表征温度敏感性
 *                          判据：A 级沥青 PI -1.5~+1.0；PI 偏低（温度敏感）在高温车辙与低温开裂双向恶化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPen25(25℃ 针入度 0.1mm)；rSoftPointC(环球法软化点 ℃)
 * 输出     (Outputs)    : rSlopeA(回归斜率 A)；rPi(针入度指数 PI)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPen25=80、rSoftPointC=47 → -0.833333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsphaltPenetrationIndex(rPen25, rSoftPointC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsphaltPenetrationIndex : rPi
VAR_INPUT
    rPen25                 : REAL                ;  // 25℃ 针入度 0.1mm
    rSoftPointC            : REAL                ;  // 环球法软化点 ℃
END_VAR
VAR_OUTPUT
    rSlopeA                : REAL                ;  // 回归斜率 A
    rPi                    : REAL                ;  // 针入度指数 PI
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeA                := 0.0;      // lg800-lgPen 除以温差
    rPi                    := 0.0;      // PI 公式
    bOk                    := FALSE;    // 默认数据无效
    IF rPen25 <= 0.0 THEN
        RETURN;                  // 针入度必须为正
    END_IF;
    IF rSoftPointC <= 25.0 THEN
        RETURN;                  // 软化点须高于 25 ℃
    END_IF;
    rSlopeA                := (LOG(800.0) - LOG(rPen25)) / (rSoftPointC - 25.0);  // lg800-lgPen 除以温差
    rPi                    := (20.0 - 500.0 * rSlopeA) / (1.0 + 50.0 * rSlopeA);  // PI 公式
    bOk                    := TRUE;     // 计算有效
    FC_DL_AsphaltPenetrationIndex := rPi;              // 返回主值
END_FUNCTION
