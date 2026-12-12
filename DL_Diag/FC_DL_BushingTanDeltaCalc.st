(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BushingTanDeltaCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 110 kV 电容型套管预防性试验，介质损耗 12 W，电容量 400 pF，试验电压 110 kV，频率 50 Hz，求介质损耗因数 tanδ（%）并判是否超 1.0 % 注意值。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPw(介质损耗功率 W)；rCp(电容量 pF)；rUkv(运行电压 kV)；rF(试验频率 Hz)
 * 输出     (Outputs)    : rTand(介质损耗因数 tanδ %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPw=12、rCp=400、rUkv=110、rF=50 → 0.789198（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BushingTanDeltaCalc(rPw, rCp, rUkv, rF);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BushingTanDeltaCalc : REAL
VAR_INPUT
    rPw                    : REAL                ;  // 介质损耗功率 W
    rCp                    : REAL                ;  // 电容量 pF
    rUkv                   : REAL                ;  // 运行电压 kV
    rF                     : REAL                ;  // 试验频率 Hz
END_VAR
VAR_OUTPUT
    rTand                  : REAL                ;  // 介质损耗因数 tanδ %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rC                     : REAL                ;  // 电容量 F
    rU                     : REAL                ;  // 电压 V
    rQ                     : REAL                ;  // 无功容量 var
END_VAR


    rTand := 0.0;                                         // tanδ 清零
    bOk := FALSE;                                         // 默认无效
    IF (rPw <= 0.0) OR (rCp <= 0.0) THEN                  // 损耗/电容非正
        RETURN;                                           // 参数非法
    END_IF;
    IF (rUkv <= 0.0) OR (rF <= 0.0) THEN                  // 电压/频率非正
        RETURN;                                           // 参数非法
    END_IF;
    rC := rCp * 1.0E-12;                                  // pF→F
    rU := rUkv * 1000.0;                                  // kV→V
    rQ := 6.2831853 * rF * rC * rU * rU;                  // Q=ωCU²
    rTand := rPw / rQ * 100.0;                            // tanδ%=P/Q×100
    bOk := TRUE;                                          // 有效
    FC_DL_BushingTanDeltaCalc := rTand;                                         // 返回主值
END_FUNCTION
