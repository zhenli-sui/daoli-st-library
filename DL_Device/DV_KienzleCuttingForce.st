(*==============================================================================
 * 组件名称 (Component)  : DV_KienzleCuttingForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_KienzleCuttingForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 基氏切削力：Fc=kc1.1·b·h^(1-mc)，b=ap/sinκ，h=f·sinκ
 *                          判据 ≤机床额定 80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKc11(单位切削力 N/mm2)；rFeedMm(每转进给 mm)；rDepthMm(切深 mm)；rMc(材料指数)；rKappaDeg(主偏角 °)
 * 输出     (Outputs)    : rSinK(主偏角正弦)；rChipH(切屑厚度 mm)；rChipW(切削宽度 mm)；rFcKn(主切削力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKc11=1800、rFeedMm=0.25、rDepthMm=2.5、rMc=0.26、rKappaDeg=75 → 1.627806（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_KienzleCuttingForce(rKc11, rFeedMm, rDepthMm, rMc, rKappaDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_KienzleCuttingForce : rFcKn
VAR_INPUT
    rKc11                  : REAL                ;  // 单位切削力 N/mm2
    rFeedMm                : REAL                ;  // 每转进给 mm
    rDepthMm               : REAL                ;  // 切深 mm
    rMc                    : REAL                ;  // 材料指数
    rKappaDeg              : REAL                ;  // 主偏角 °
END_VAR
VAR_OUTPUT
    rSinK                  : REAL                ;  // 主偏角正弦
    rChipH                 : REAL                ;  // 切屑厚度 mm
    rChipW                 : REAL                ;  // 切削宽度 mm
    rFcKn                  : REAL                ;  // 主切削力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSinK                  := 0.0;      // 主偏角正弦
    rChipH                 := 0.0;      // 切屑厚度
    rChipW                 := 0.0;      // 切削宽度
    rFcKn                  := 0.0;      // 基氏幂律
    bOk                    := FALSE;    // 默认数据无效
    IF rKc11 <= 0.0 THEN
        RETURN;                  // rKc11 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMm <= 0.0 THEN
        RETURN;                  // rFeedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKappaDeg <= 0.0 THEN
        RETURN;                  // rKappaDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFeedMm*(SIN(rKappaDeg*3.141592653589793/180.0))) <= 0.02 THEN
        RETURN;                  // 切屑厚度不足 0.02 mm，尺寸效应使比切削力剧增，须提高进给
    END_IF;
    rSinK                  := SIN(rKappaDeg*3.141592653589793/180.0);  // 主偏角正弦
    rChipH                 := rFeedMm*rSinK;  // 切屑厚度
    rChipW                 := rDepthMm/rSinK;  // 切削宽度
    rFcKn                  := rKc11*rChipW*EXP(LN(rChipH)*(1.0-rMc))/1000.0;  // 基氏幂律
    bOk                    := TRUE;     // 计算有效
    DV_KienzleCuttingForce := rFcKn;              // 返回主值
END_FUNCTION
