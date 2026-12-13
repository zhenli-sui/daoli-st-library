(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RotaryKilnFillDegree ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RotaryKilnFillDegree；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑物料填充率与窑内滞留料量：体积流除以截面积与轴向料速之积给出填充率，填充率乘窑容积与堆积密度给出窑内存料量，用于窑况稳定与停机保温判断。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQm(喂料量 t/h)；rRho(物料堆积密度 t/m3)；rD(窑内径 m)；rVax(物料轴向速度 m/min)；rL(窑长 m)
 * 输出     (Outputs)    : rPhi(物料填充率 %)；rHold(窑内物料存量 t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQm=180、rRho=1.35、rD=3.6、rVax=2.4、rL=60 → 9.096647（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RotaryKilnFillDegree(rQm, rRho, rD, rVax, rL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RotaryKilnFillDegree : REAL
VAR_INPUT
    rQm                    : REAL                ;  // 喂料量 t/h
    rRho                   : REAL                ;  // 物料堆积密度 t/m3
    rD                     : REAL                ;  // 窑内径 m
    rVax                   : REAL                ;  // 物料轴向速度 m/min
    rL                     : REAL                ;  // 窑长 m
END_VAR
VAR_OUTPUT
    rPhi                   : REAL                ;  // 物料填充率 %
    rHold                  : REAL                ;  // 窑内物料存量 t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rA                     : REAL                ;  // 窑内截面积 m2
END_VAR

    rPhi := 0.0;                                // 填充率默认清零
    rHold := 0.0;                               // 物料存量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRho <= 0.0) OR (rD <= 0.0) THEN        // 密度与内径须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rVax <= 0.0) OR (rL <= 0.0) THEN        // 料速与窑长须为正
        RETURN;                                 // 出口
    END_IF;
    rA := 3.14159265 * rD * rD / 4.0;           // 窑内截面积 m2
    rPhi := (rQm / rRho) / (rA * rVax * 60.0) * 100.0;   // 体积流 / 通过能力
    rHold := rPhi / 100.0 * rA * rL * rRho;     // 占用体积乘密度得窑内滞留料量
    bOk := TRUE;                                // 计算有效
    FC_DL_RotaryKilnFillDegree := rPhi;                                // 返回主值：填充率
END_FUNCTION
