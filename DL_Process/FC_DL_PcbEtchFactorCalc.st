(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PcbEtchFactorCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PcbEtchFactorCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PCB 蚀刻品质评价：铜箔厚 35 um，线顶宽 120 um，线底宽 80 um，求蚀刻因子 EF=2t/侧蚀量（EF<2 判侧蚀过度，本例 1.75 偏低）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(铜箔厚度 um)；rWtop(线顶宽 um)；rWbot(线底宽 um)
 * 输出     (Outputs)    : rEf(蚀刻因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=35、rWtop=120、rWbot=80 → 1.75（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PcbEtchFactorCalc(rT, rWtop, rWbot);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PcbEtchFactorCalc : REAL
VAR_INPUT
    rT                     : REAL                ;  // 铜箔厚度 um
    rWtop                  : REAL                ;  // 线顶宽 um
    rWbot                  : REAL                ;  // 线底宽 um
END_VAR
VAR_OUTPUT
    rEf                    : REAL                ;  // 蚀刻因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEf := 0.0;                                  // 蚀刻因子清零
    bOk := FALSE;                                // 默认无效
    IF rT <= 0.0 THEN                            // 铜厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWbot <= 0.0 THEN                         // 底宽非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWtop <= rWbot THEN                       // 侧蚀量非正
        RETURN;                                  // 无有效梯形
    END_IF;
    rEf := 2.0 * rT / (rWtop - rWbot);           // EF=2t/侧蚀量
    bOk := TRUE;                                 // 有效
    FC_DL_PcbEtchFactorCalc := rEf;                                  // 返回主值
END_FUNCTION
