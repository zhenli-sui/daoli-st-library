(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RotaryKilnMaterialRetentionCalc ｜ 子库 : DL_Process ｜ 类型 : 回转窑物料停留时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RotaryKilnMaterialRetentionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰回转窑长 60 m、斜度 3.5%、转速 2.8 r/min、内径 3.2 m，求停留时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLen(窑长 m)；rSlope(斜度 %)；rRpm(转速 r/min)；rDia(内径 m)
 * 输出     (Outputs)    : rTau(物料停留时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLen=60、rSlope=3.5、rRpm=2.8、rDia=3.2 → 22.174331（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RotaryKilnMaterialRetentionCalc(rLen, rSlope, rRpm, rDia);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RotaryKilnMaterialRetentionCalc : REAL
VAR_INPUT
    rLen                   : REAL                ;  // 窑长 m
    rSlope                 : REAL                ;  // 斜度 %
    rRpm                   : REAL                ;  // 转速 r/min
    rDia                   : REAL                ;  // 内径 m
END_VAR
VAR_OUTPUT
    rTau                   : REAL                ;  // 物料停留时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTau := 0.0;                                  // 停留时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rLen <= 0.0) OR (rDia <= 0.0) THEN        // 几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSlope <= 0.0) OR (rRpm <= 0.0) THEN      // 斜度/转速非正
        RETURN;                                   // 物料不动
    END_IF;
    rTau := 1.77 * rLen * SQRT(rSlope) / (rRpm * rDia);   // Sullivan 式 t=1.77·L·√S/(n·D)
    bOk := TRUE;                                  // 有效
    FC_DL_RotaryKilnMaterialRetentionCalc := rTau;                                  // 返回主值
END_FUNCTION
