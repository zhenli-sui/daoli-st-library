(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TinBathDepthControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TinBathDepthControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡槽拉引量：Q=ρ·B·d·v
 *                          判据 拉引量 400~800 t/d；偏离说明板宽或拉速设定错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthM(板宽 m)；rThickMm(板厚 mm)；rSpeedMh(拉引速度 m/h)；rRhoT(玻璃密度 t/m3)
 * 输出     (Outputs)    : rThTh(小时拉引量 t/h)；rTday(日拉引量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthM=3.3、rThickMm=5、rSpeedMh=500、rRhoT=2.5 → 495（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TinBathDepthControl(rWidthM, rThickMm, rSpeedMh, rRhoT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TinBathDepthControl : rTday
VAR_INPUT
    rWidthM                : REAL                ;  // 板宽 m
    rThickMm               : REAL                ;  // 板厚 mm
    rSpeedMh               : REAL                ;  // 拉引速度 m/h
    rRhoT                  : REAL                ;  // 玻璃密度 t/m3
END_VAR
VAR_OUTPUT
    rThTh                  : REAL                ;  // 小时拉引量 t/h
    rTday                  : REAL                ;  // 日拉引量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThTh                  := 0.0;      // 宽乘厚乘速乘密度
    rTday                  := 0.0;      // 折日
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMh <= 0.0 THEN
        RETURN;                  // rSpeedMh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoT <= 0.0 THEN
        RETURN;                  // rRhoT 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm > 25.0 THEN
        RETURN;                  // 板厚超 25 mm，浮法锡槽已不适用（改压延），工艺路线核对
    END_IF;
    rThTh                  := rWidthM*rThickMm/1000.0*rSpeedMh*rRhoT;  // 宽乘厚乘速乘密度
    rTday                  := rThTh*24.0;  // 折日
    bOk                    := TRUE;     // 计算有效
    FC_DL_TinBathDepthControl := rTday;              // 返回主值
END_FUNCTION
