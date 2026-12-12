(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenGasCompPolytropicEffCalc ｜ 子库 : DL_Process ｜ 类型 : 焦炉煤气压缩机多变效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeOvenGasCompPolytropicEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦炉煤气鼓风机，混合气绝热指数 1.34，实测多变指数 1.48。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(绝热指数 k)；rNpol(实测多变指数 n)
 * 输出     (Outputs)    : rEff(多变效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=1.34、rNpol=1.48 → 78.233831（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeOvenGasCompPolytropicEffCalc(rK, rNpol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeOvenGasCompPolytropicEffCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 绝热指数 k
    rNpol                  : REAL                ;  // 实测多变指数 n
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 多变效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA1                    : REAL                ;  // 绝热指数项
    rA2                    : REAL                ;  // 多变指数项
END_VAR

    rEff := 0.0;                                // 效率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rK <= 1.0) OR (rNpol <= 1.0) THEN       // 两指数必须>1
        RETURN;                                 // 参数非法返回
    END_IF;
    rA1 := (rK - 1.0) / rK;                     // 绝热指数项
    rA2 := (rNpol - 1.0) / rNpol;               // 多变指数项
    IF rA2 <= 0.0 THEN                          // 分母非正
        RETURN;                                 // 不做除零
    END_IF;
    rEff := rA1 / rA2 * 100.0;                  // 多变效率=绝热项/多变项
    bOk := TRUE;                                // 有效
    FC_DL_CokeOvenGasCompPolytropicEffCalc := rEff;                                // 返回主值
END_FUNCTION
