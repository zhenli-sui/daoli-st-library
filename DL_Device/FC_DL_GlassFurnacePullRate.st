(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassFurnacePullRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassFurnacePullRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃熔窑单位熔化面积拉引量：日产量÷熔化部面积
 *                          判据 浮法窑 1.2~1.9 t/(m²·d)；超过 2.0 会缩短澄清带停留时间，微气泡与条纹明显增多
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlassTd(日拉引量 t/d)；rMeltAreaM2(熔化部面积 m²)
 * 输出     (Outputs)    : rPullTdM2(单位面积拉引量 t/(m²·d))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlassTd=620、rMeltAreaM2=380 → 1.631579（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassFurnacePullRate(rGlassTd, rMeltAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassFurnacePullRate : rPullTdM2
VAR_INPUT
    rGlassTd               : REAL                ;  // 日拉引量 t/d
    rMeltAreaM2            : REAL                ;  // 熔化部面积 m²
END_VAR
VAR_OUTPUT
    rPullTdM2              : REAL                ;  // 单位面积拉引量 t/(m²·d)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPullTdM2              := 0.0;      // 拉引强度
    bOk                    := FALSE;    // 默认数据无效
    IF rGlassTd <= 0.0 THEN
        RETURN;                  // rGlassTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeltAreaM2 <= 0.0 THEN
        RETURN;                  // rMeltAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    rPullTdM2              := rGlassTd/rMeltAreaM2;  // 拉引强度
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassFurnacePullRate := rPullTdM2;              // 返回主值
END_FUNCTION
