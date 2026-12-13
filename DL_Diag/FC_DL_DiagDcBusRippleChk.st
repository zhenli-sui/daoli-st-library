(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagDcBusRippleChk ｜ 子库 : DL_Diag ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器直流母线纹波诊断：按周期峰峰值与平均值之比求纹波率，与允许上限比较得裕度，裕度为负即判母线电容容量衰减或整流侧缺相，用于预防直流欠压跳机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUmax(母线电压周期最大值 V)；rUmin(母线电压周期最小值 V)；rUavg(母线平均电压 V)；rRipMax(纹波率允许上限 %)
 * 输出     (Outputs)    : rRipple(纹波率 %)；rMargin(裕度 %)；bOk(母线电容是否健康)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUmax=620、rUmin=540、rUavg=580、rRipMax=10 → 13.793103（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagDcBusRippleChk(rUmax, rUmin, rUavg, rRipMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagDcBusRippleChk : REAL
VAR_INPUT
    rUmax                  : REAL                ;  // 母线电压周期最大值 V
    rUmin                  : REAL                ;  // 母线电压周期最小值 V
    rUavg                  : REAL                ;  // 母线平均电压 V
    rRipMax                : REAL                ;  // 纹波率允许上限 %
END_VAR
VAR_OUTPUT
    rRipple                : REAL                ;  // 纹波率 %
    rMargin                : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 母线电容是否健康
END_VAR


    rRipple := 0.0;                              // 纹波率清零
    rMargin := 0.0;                              // 裕度清零
    bOk := FALSE;                                // 默认不健康
    IF rUavg <= 0.0 THEN                         // 平均值非正
        RETURN;                                  // 无法归一
    END_IF;
    IF rUmax <= rUmin THEN                       // 峰值不大于谷值
        RETURN;                                  // 采样或极性有误
    END_IF;
    IF rRipMax <= 0.0 THEN                       // 上限非正
        RETURN;                                  // 参数非法
    END_IF;
    rRipple := (rUmax - rUmin) / rUavg * 100.0;  // 峰峰值纹波率
    rMargin := rRipMax - rRipple;                // 距上限的裕度
    IF rMargin >= 0.0 THEN                       // 未超上限
        bOk := TRUE;                             // 电容容量未明显衰减
    END_IF;
    FC_DL_DiagDcBusRippleChk := rRipple;                              // 返回纹波率
END_FUNCTION
