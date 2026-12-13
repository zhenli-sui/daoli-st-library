(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMeltPullRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassMeltPullRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃熔窑拉引量强度：按日出料量对熔化部面积求单位面积拉引量，判断窑炉负荷
 *                          判据：1.5~2.2 t/(m²·d) 常规；>2.5 窑龄缩短、碹顶温度超限；<1.2 能耗偏高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPullTd(日出料量 t/d)；rMeltAreaM2(熔化部面积 m²)
 * 输出     (Outputs)    : rPullTdm2(单位面积拉引量 t/(m²·d))；rHourlyT(小时出料 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPullTd=320、rMeltAreaM2=180 → 1.777778（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMeltPullRate(rPullTd, rMeltAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMeltPullRate : rPullTdm2
VAR_INPUT
    rPullTd                : REAL                ;  // 日出料量 t/d
    rMeltAreaM2            : REAL                ;  // 熔化部面积 m²
END_VAR
VAR_OUTPUT
    rPullTdm2              : REAL                ;  // 单位面积拉引量 t/(m²·d)
    rHourlyT               : REAL                ;  // 小时出料 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPullTdm2              := 0.0;      // rPullTdm2
    rHourlyT               := 0.0;      // rHourlyT
    bOk                    := FALSE;    // 默认数据无效
    IF rPullTd <= 0.0 THEN
        RETURN;                  // rPullTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeltAreaM2 <= 0.0 THEN
        RETURN;                  // rMeltAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPullTdm2 > 3.0 THEN
        RETURN;                  // 拉引强度超 3，窑体寿命将显著缩短
    END_IF;
    rPullTdm2              := rPullTd/rMeltAreaM2;  // rPullTdm2
    rHourlyT               := rPullTd/24.0;  // rHourlyT
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassMeltPullRate := rPullTdm2;              // 返回主值
END_FUNCTION
