(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintColorDeltaECalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   印品色差 ΔE（CIE76 欧氏距离近似）与容差判定。
 *   输入标准样与实测样 Lab 三刺激值，输出色差与是否在容差内，
 *   供闭环追色与批次判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CIELAB 1976 色差定义 ΔE=sqrt(ΔL²+Δa²+Δb²) 与印刷行业容差惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : L 0..100；a/b -128..127；容差 0.5..10
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rL1               : REAL ｜ 标准样 L*
// [IN] ra1               : REAL ｜ 标准样 a*
// [IN] rb1               : REAL ｜ 标准样 b*
// [IN] rL2               : REAL ｜ 实测样 L*
// [IN] ra2               : REAL ｜ 实测样 a*
// [IN] rb2               : REAL ｜ 实测样 b*
// [IN] rTolDE            : REAL ｜ 容差 ΔE
// [OUT] bInTol            : BOOL ｜ 是否在容差内
// 计算口径 / formula: dE=sqrt((L1-L2)²+(a1-a2)²+(b1-b2)²)；dE<=tol 判合格
// 调用示例 / usage:
//   rDe := FC_DL_PrintColorDeltaECalc(62.1, 12.4, 41.8, 61.5, 12.9, 41.2, 2.0, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintColorDeltaECalc : REAL
VAR_INPUT
        rL1    : REAL ;  // 标准 L*
        ra1    : REAL ;  // 标准 a*
        rb1    : REAL ;  // 标准 b*
        rL2    : REAL ;  // 实测 L*
        ra2    : REAL ;  // 实测 a*
        rb2    : REAL ;  // 实测 b*
        rTolDE : REAL ;  // 容差 ΔE

END_VAR
VAR_OUTPUT
        bInTol : BOOL ;  // 容差内

END_VAR
VAR
        rDl : REAL ;  // 明度差
        rDa : REAL ;  // 红绿差
        rDb : REAL ;  // 黄蓝差
        rDe : REAL ;  // 色差
END_VAR
        bInTol := FALSE;
        IF rTolDE <= 0.0 THEN
            FC_DL_PrintColorDeltaECalc := 0.0;
            RETURN;
        END_IF;
        rDl := rL1 - rL2;
        rDa := ra1 - ra2;
        rDb := rb1 - rb2;
        rDe := SQRT(rDl * rDl + rDa * rDa + rDb * rDb);
        (* 平方和求根，三通道权重相同（CIE76 未加权） *)
        bInTol := rDe <= rTolDE;
        FC_DL_PrintColorDeltaECalc := rDe;
END_FUNCTION
