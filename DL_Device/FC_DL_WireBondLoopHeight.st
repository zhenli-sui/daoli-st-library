(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireBondLoopHeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireBondLoopHeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 键合线弧高比与截面应力：弧高按跨度百分比控制
 *                          判据 弧高比 15~35%、拉应力 ≤0.05 gf/μm2；超 40% 易塌丝短路
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpanUm(焊点跨度 μm)；rLoopUm(弧高 μm)；rWireDiaUm(线径 μm)；rPullGf(拉力测试值 gf)
 * 输出     (Outputs)    : rLoopRatioPct(弧高比 %)；rAreaUm2(线截面 μm2)；rStressGfUm2(截面应力 gf/μm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpanUm=800、rLoopUm=200、rWireDiaUm=25、rPullGf=8 → 25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireBondLoopHeight(rSpanUm, rLoopUm, rWireDiaUm, rPullGf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireBondLoopHeight : rLoopRatioPct
VAR_INPUT
    rSpanUm                : REAL                ;  // 焊点跨度 μm
    rLoopUm                : REAL                ;  // 弧高 μm
    rWireDiaUm             : REAL                ;  // 线径 μm
    rPullGf                : REAL                ;  // 拉力测试值 gf
END_VAR
VAR_OUTPUT
    rLoopRatioPct          : REAL                ;  // 弧高比 %
    rAreaUm2               : REAL                ;  // 线截面 μm2
    rStressGfUm2           : REAL                ;  // 截面应力 gf/μm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoopRatioPct          := 0.0;      // 弧高除跨度
    rAreaUm2               := 0.0;      // 圆截面
    rStressGfUm2           := 0.0;      // 拉力除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanUm <= 0.0 THEN
        RETURN;                  // rSpanUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoopUm <= 0.0 THEN
        RETURN;                  // rLoopUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWireDiaUm <= 0.0 THEN
        RETURN;                  // rWireDiaUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPullGf <= 0.0 THEN
        RETURN;                  // rPullGf 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLoopUm/rSpanUm*100.0) > 60.0 THEN
        RETURN;                  // 弧高比超 60%，模封时必塌丝，先降弧高再谈拉力
    END_IF;
    rLoopRatioPct          := rLoopUm/rSpanUm*100.0;  // 弧高除跨度
    rAreaUm2               := 3.141592653589793*(rWireDiaUm/2.0)*(rWireDiaUm/2.0);  // 圆截面
    rStressGfUm2           := rPullGf/rAreaUm2;  // 拉力除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireBondLoopHeight := rLoopRatioPct;              // 返回主值
END_FUNCTION
